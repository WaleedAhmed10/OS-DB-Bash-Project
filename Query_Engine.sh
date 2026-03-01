#!/bin/bash


SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/components.sh"

function parse_where_clause() {
    local table_file=$1
    local where_clause=$2
    local result_file=$3
    
    if [ -z "$where_clause" ]; then
        cat "$table_file" > "$result_file"
        return 0
    fi
    
    > "$result_file"
    while IFS= read -r row; do
        if evaluate_condition "$row" "$where_clause" "$table_file"; then
            echo "$row" >> "$result_file"
        fi
    done < "$table_file"
}

function evaluate_condition() {
    local row=$1
    local condition=$2
    local table_file=$3
    
    if [[ "$condition" =~ " OR " ]] || [[ "$condition" =~ " or " ]]; then
        IFS=' OR ' read -ra OR_PARTS <<< "${condition// or / OR }"
        for part in "${OR_PARTS[@]}"; do
            if evaluate_condition "$row" "$part" "$table_file"; then
                return 0
            fi
        done
        return 1
    fi
    
    if [[ "$condition" =~ " AND " ]] || [[ "$condition" =~ " and " ]]; then
        IFS=' AND ' read -ra AND_PARTS <<< "${condition// and / AND }"
        for part in "${AND_PARTS[@]}"; do
            if ! evaluate_condition "$row" "$part" "$table_file"; then
                return 1
            fi
        done
        return 0
    fi
    
    if [[ "$condition" =~ ^[[:space:]]*NOT[[:space:]]+ ]] || [[ "$condition" =~ ^[[:space:]]*not[[:space:]]+ ]]; then
        local inner_condition="${condition#*NOT }"
        inner_condition="${inner_condition#*not }"
        if evaluate_condition "$row" "$inner_condition" "$table_file"; then
            return 1
        else
            return 0
        fi
    fi
    
    condition="${condition#(}"
    condition="${condition%)}"
    condition=$(echo "$condition" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')
    
    local column_name=""
    local operator=""
    local value=""
    
    if [[ "$condition" =~ (.+)[[:space:]]+LIKE[[:space:]]+(.+) ]] || [[ "$condition" =~ (.+)[[:space:]]+like[[:space:]]+(.+) ]]; then
        column_name=$(echo "${BASH_REMATCH[1]}" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')
        value=$(echo "${BASH_REMATCH[2]}" | sed "s/^['\"]//;s/['\"]$//")
        return $(evaluate_like "$row" "$column_name" "$value" "$table_file")
    fi
    
    if [[ "$condition" =~ (.+)[[:space:]]+BETWEEN[[:space:]]+(.+)[[:space:]]+AND[[:space:]]+(.+) ]] || [[ "$condition" =~ (.+)[[:space:]]+between[[:space:]]+(.+)[[:space:]]+and[[:space:]]+(.+) ]]; then
        column_name=$(echo "${BASH_REMATCH[1]}" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')
        local lower=$(echo "${BASH_REMATCH[2]}" | sed "s/^['\"]//;s/['\"]$//")
        local upper=$(echo "${BASH_REMATCH[3]}" | sed "s/^['\"]//;s/['\"]$//")
        return $(evaluate_between "$row" "$column_name" "$lower" "$upper" "$table_file")
    fi
    
    if [[ "$condition" =~ (.+)[[:space:]]+IN[[:space:]]*\((.+)\) ]] || [[ "$condition" =~ (.+)[[:space:]]+in[[:space:]]*\((.+)\) ]]; then
        column_name=$(echo "${BASH_REMATCH[1]}" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')
        local values=$(echo "${BASH_REMATCH[2]}" | sed "s/['\"]//g")
        return $(evaluate_in "$row" "$column_name" "$values" "$table_file")
    fi
    
    if [[ "$condition" =~ (.+)(!=|<=|>=|=|<|>)(.+) ]]; then
        column_name=$(echo "${BASH_REMATCH[1]}" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')
        operator="${BASH_REMATCH[2]}"
        value=$(echo "${BASH_REMATCH[3]}" | sed "s/^['\"]//;s/['\"]$//;s/^[[:space:]]*//;s/[[:space:]]*$//")
        return $(evaluate_comparison "$row" "$column_name" "$operator" "$value" "$table_file")
    fi
    
    return 1
}

function get_column_value() {
    local row=$1
    local column_name=$2
    local table_file=$3
    
    local table_dir=$(dirname "$table_file")
    local table_name=$(basename "$table_file")
    local metadata_file="$table_dir/$table_name.md"
    
    local col_index=$(awk -F: -v col="$column_name" 'NR>3 && $1==col {print NR-3}' "$metadata_file")
    
    if [ -z "$col_index" ]; then
        echo ""
        return 1
    fi
    
    echo "$row" | awk -F';' -v idx="$col_index" '{print $idx}'
}

function evaluate_like() {
    local row=$1
    local column_name=$2
    local pattern=$3
    local table_file=$4
    
    local col_value=$(get_column_value "$row" "$column_name" "$table_file")
    
    pattern="${pattern//%/.*}"
    pattern="${pattern//_/.}"
    
    if [[ "$col_value" =~ ^${pattern}$ ]]; then
        return 0
    else
        return 1
    fi
}

function evaluate_between() {
    local row=$1
    local column_name=$2
    local lower=$3
    local upper=$4
    local table_file=$5
    
    local col_value=$(get_column_value "$row" "$column_name" "$table_file")
    
    if [[ "$col_value" =~ ^[0-9]+\.?[0-9]*$ ]] && [[ "$lower" =~ ^[0-9]+\.?[0-9]*$ ]] && [[ "$upper" =~ ^[0-9]+\.?[0-9]*$ ]]; then
        if (( $(echo "$col_value >= $lower && $col_value <= $upper" | bc -l) )); then
            return 0
        fi
    else
        if [[ "$col_value" > "$lower" || "$col_value" == "$lower" ]] && [[ "$col_value" < "$upper" || "$col_value" == "$upper" ]]; then
            return 0
        fi
    fi
    
    return 1
}

function evaluate_in() {
    local row=$1
    local column_name=$2
    local values=$3
    local table_file=$4
    
    local col_value=$(get_column_value "$row" "$column_name" "$table_file")
    
    IFS=',' read -ra VALUE_ARRAY <<< "$values"
    for val in "${VALUE_ARRAY[@]}"; do
        val=$(echo "$val" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')
        if [ "$col_value" == "$val" ]; then
            return 0
        fi
    done
    
    return 1
}

function evaluate_comparison() {
    local row=$1
    local column_name=$2
    local operator=$3
    local value=$4
    local table_file=$5
    
    local col_value=$(get_column_value "$row" "$column_name" "$table_file")
    
    if [[ "$col_value" =~ ^[0-9]+\.?[0-9]*$ ]] && [[ "$value" =~ ^[0-9]+\.?[0-9]*$ ]]; then
        case "$operator" in
            "=")
                [ "$col_value" == "$value" ] && return 0 || return 1
                ;;
            "!=")
                [ "$col_value" != "$value" ] && return 0 || return 1
                ;;
            "<")
                (( $(echo "$col_value < $value" | bc -l) )) && return 0 || return 1
                ;;
            ">")
                (( $(echo "$col_value > $value" | bc -l) )) && return 0 || return 1
                ;;
            "<=")
                (( $(echo "$col_value <= $value" | bc -l) )) && return 0 || return 1
                ;;
            ">=")
                (( $(echo "$col_value >= $value" | bc -l) )) && return 0 || return 1
                ;;
        esac
    else
        case "$operator" in
            "=")
                [ "$col_value" == "$value" ] && return 0 || return 1
                ;;
            "!=")
                [ "$col_value" != "$value" ] && return 0 || return 1
                ;;
            "<")
                [[ "$col_value" < "$value" ]] && return 0 || return 1
                ;;
            ">")
                [[ "$col_value" > "$value" ]] && return 0 || return 1
                ;;
            "<=")
                [[ "$col_value" < "$value" || "$col_value" == "$value" ]] && return 0 || return 1
                ;;
            ">=")
                [[ "$col_value" > "$value" || "$col_value" == "$value" ]] && return 0 || return 1
                ;;
        esac
    fi
    
    return 1
}

function build_where_query() {
    local table_file=$1
    local table_dir=$(dirname "$table_file")
    local table_name=$(basename "$table_file")
    local metadata_file="$table_dir/$table_name.md"
    
    local columns=$(awk -F: 'NR>3 {print $1}' "$metadata_file" | tr '\n' ', ' | sed 's/,$//')
    
    where_clause=$(zenity --entry --width=600 --height=150 \
        --title="Advanced WHERE Clause" \
        --text="Available columns: $columns\n\nExamples:\n• age > 25 AND city = 'Cairo'\n• name LIKE 'A%' OR email LIKE '%@gmail.com'\n• salary BETWEEN 3000 AND 5000\n• status IN ('active', 'pending')\n• NOT (age < 18)\n\nEnter WHERE clause (leave empty for all records):")
    
    if [ $? -eq 1 ]; then
        return 1
    fi
    
    echo "$where_clause"
    return 0
}
