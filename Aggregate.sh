#!/bin/bash

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/components.sh"
source "$SCRIPT_DIR/Query_Engine.sh"

function Aggregate_Menu() {
    current_dir=$(pwd)
    DB_name=$(basename "$current_dir")
    local Tables_list=$(ls "$current_dir/")

    selected_tb=$(zenity --list --width=400 --height=300 \
        --title="🔢 Aggregate Functions - $DB_name.db" \
        --text="Choose a Table:" \
        --column="📊 Tables" $Tables_list)

    if [ $? -eq 1 ]; then
        Menu_Table $DB_name
    fi

    table_name=$selected_tb
    table_file="$table_name/$table_name"
    metadata_file="$table_name/$table_name.md"

    column_names=$(awk -F: 'NR>3 {print $1}' "$metadata_file")

    operation=$(zenity --list --width=400 --height=350 \
        --title="Select Aggregate Operation" \
        --text="Choose an aggregate function:" \
        --column="🔢 Function" \
        "COUNT - Count records" \
        "SUM - Sum values" \
        "AVG - Average values" \
        "MIN - Minimum value" \
        "MAX - Maximum value" \
        "GROUP BY - Group and aggregate")

    if [ $? -eq 1 ]; then
        Aggregate_Menu
    fi

    case "${operation%% -*}" in
        "COUNT")
            perform_count "$table_file" "$metadata_file" "$column_names"
            ;;
        "SUM")
            perform_sum "$table_file" "$metadata_file" "$column_names"
            ;;
        "AVG")
            perform_avg "$table_file" "$metadata_file" "$column_names"
            ;;
        "MIN")
            perform_min "$table_file" "$metadata_file" "$column_names"
            ;;
        "MAX")
            perform_max "$table_file" "$metadata_file" "$column_names"
            ;;
        "GROUP")
            perform_group_by "$table_file" "$metadata_file" "$column_names"
            ;;
    esac

    Aggregate_Menu
}

function perform_count() {
    local table_file=$1
    local metadata_file=$2
    local column_names=$3

    zenity --question --width=400 --height=150 \
        --text="Do you want to count with a WHERE condition?"

    if [ $? -eq 0 ]; then
        where_clause=$(build_where_query "$table_file")
        temp_file="/tmp/query_result_$$.txt"
        parse_where_clause "$table_file" "$where_clause" "$temp_file"
        count=$(wc -l < "$temp_file")
        rm -f "$temp_file"
    else
        count=$(wc -l < "$table_file")
    fi

    zenity --info --width=400 --height=150 \
        --title="📊 COUNT Result" \
        --text="Total Records: <b>$count</b>"
}

function perform_sum() {
    local table_file=$1
    local metadata_file=$2
    local column_names=$3

    selected_col=$(zenity --list --width=400 --height=300 \
        --title="Select Column for SUM" \
        --text="Choose a numeric column:" \
        --column="📊 Columns" $column_names)

    if [ $? -eq 1 ]; then
        return
    fi

    col_index=$(awk -F: -v col="$selected_col" 'NR>3 && $1==col {print NR-3}' "$metadata_file")

    zenity --question --width=400 --height=150 \
        --text="Do you want to filter with WHERE condition?"

    if [ $? -eq 0 ]; then
        where_clause=$(build_where_query "$table_file")
        temp_file="/tmp/query_result_$$.txt"
        parse_where_clause "$table_file" "$where_clause" "$temp_file"
        sum=$(awk -F';' -v idx="$col_index" '{sum+=$idx} END {print sum}' "$temp_file")
        rm -f "$temp_file"
    else
        sum=$(awk -F';' -v idx="$col_index" '{sum+=$idx} END {print sum}' "$table_file")
    fi

    zenity --info --width=400 --height=150 \
        --title="📊 SUM Result" \
        --text="SUM($selected_col) = <b>$sum</b>"
}

function perform_avg() {
    local table_file=$1
    local metadata_file=$2
    local column_names=$3

    selected_col=$(zenity --list --width=400 --height=300 \
        --title="Select Column for AVG" \
        --text="Choose a numeric column:" \
        --column="📊 Columns" $column_names)

    if [ $? -eq 1 ]; then
        return
    fi

    col_index=$(awk -F: -v col="$selected_col" 'NR>3 && $1==col {print NR-3}' "$metadata_file")

    zenity --question --width=400 --height=150 \
        --text="Do you want to filter with WHERE condition?"

    if [ $? -eq 0 ]; then
        where_clause=$(build_where_query "$table_file")
        temp_file="/tmp/query_result_$$.txt"
        parse_where_clause "$table_file" "$where_clause" "$temp_file"
        avg=$(awk -F';' -v idx="$col_index" '{sum+=$idx; count++} END {if(count>0) print sum/count; else print 0}' "$temp_file")
        rm -f "$temp_file"
    else
        avg=$(awk -F';' -v idx="$col_index" '{sum+=$idx; count++} END {if(count>0) print sum/count; else print 0}' "$table_file")
    fi

    zenity --info --width=400 --height=150 \
        --title="📊 AVG Result" \
        --text="AVG($selected_col) = <b>$avg</b>"
}

function perform_min() {
    local table_file=$1
    local metadata_file=$2
    local column_names=$3

    selected_col=$(zenity --list --width=400 --height=300 \
        --title="Select Column for MIN" \
        --text="Choose a column:" \
        --column="📊 Columns" $column_names)

    if [ $? -eq 1 ]; then
        return
    fi

    col_index=$(awk -F: -v col="$selected_col" 'NR>3 && $1==col {print NR-3}' "$metadata_file")

    zenity --question --width=400 --height=150 \
        --text="Do you want to filter with WHERE condition?"

    if [ $? -eq 0 ]; then
        where_clause=$(build_where_query "$table_file")
        temp_file="/tmp/query_result_$$.txt"
        parse_where_clause "$table_file" "$where_clause" "$temp_file"
        min=$(awk -F';' -v idx="$col_index" 'NR==1 {min=$idx} {if($idx<min) min=$idx} END {print min}' "$temp_file")
        rm -f "$temp_file"
    else
        min=$(awk -F';' -v idx="$col_index" 'NR==1 {min=$idx} {if($idx<min) min=$idx} END {print min}' "$table_file")
    fi

    zenity --info --width=400 --height=150 \
        --title="📊 MIN Result" \
        --text="MIN($selected_col) = <b>$min</b>"
}

function perform_max() {
    local table_file=$1
    local metadata_file=$2
    local column_names=$3

    selected_col=$(zenity --list --width=400 --height=300 \
        --title="Select Column for MAX" \
        --text="Choose a column:" \
        --column="📊 Columns" $column_names)

    if [ $? -eq 1 ]; then
        return
    fi

    col_index=$(awk -F: -v col="$selected_col" 'NR>3 && $1==col {print NR-3}' "$metadata_file")

    zenity --question --width=400 --height=150 \
        --text="Do you want to filter with WHERE condition?"

    if [ $? -eq 0 ]; then
        where_clause=$(build_where_query "$table_file")
        temp_file="/tmp/query_result_$$.txt"
        parse_where_clause "$table_file" "$where_clause" "$temp_file"
        max=$(awk -F';' -v idx="$col_index" 'NR==1 {max=$idx} {if($idx>max) max=$idx} END {print max}' "$temp_file")
        rm -f "$temp_file"
    else
        max=$(awk -F';' -v idx="$col_index" 'NR==1 {max=$idx} {if($idx>max) max=$idx} END {print max}' "$table_file")
    fi

    zenity --info --width=400 --height=150 \
        --title="📊 MAX Result" \
        --text="MAX($selected_col) = <b>$max</b>"
}

function perform_group_by() {
    local table_file=$1
    local metadata_file=$2
    local column_names=$3

    group_col=$(zenity --list --width=400 --height=300 \
        --title="GROUP BY - Select Grouping Column" \
        --text="Choose column to group by:" \
        --column="📊 Columns" $column_names)

    if [ $? -eq 1 ]; then
        return
    fi

    agg_function=$(zenity --list --width=400 --height=300 \
        --title="Select Aggregate Function" \
        --text="Choose function to apply:" \
        --column="Function" "COUNT" "SUM" "AVG" "MIN" "MAX")

    if [ $? -eq 1 ]; then
        return
    fi

    target_col=""
    if [[ "$agg_function" != "COUNT" ]]; then
        target_col=$(zenity --list --width=400 --height=300 \
            --title="Select Target Column" \
            --text="Choose column to aggregate:" \
            --column="📊 Columns" $column_names)

        if [ $? -eq 1 ]; then
            return
        fi
    fi

    group_idx=$(awk -F: -v col="$group_col" 'NR>3 && $1==col {print NR-3}' "$metadata_file")
    
    if [[ "$agg_function" != "COUNT" ]]; then
        target_idx=$(awk -F: -v col="$target_col" 'NR>3 && $1==col {print NR-3}' "$metadata_file")
    fi

    temp_result="/tmp/group_result_$$.txt"
    > "$temp_result"

    case "$agg_function" in
        "COUNT")
            awk -F';' -v idx="$group_idx" '{count[$idx]++} END {for(val in count) print val " | " count[val]}' "$table_file" | sort > "$temp_result"
            result_text="$group_col | COUNT\n$(cat $temp_result)"
            ;;
        "SUM")
            awk -F';' -v gidx="$group_idx" -v tidx="$target_idx" '{sum[$gidx]+=$tidx} END {for(val in sum) print val " | " sum[val]}' "$table_file" | sort > "$temp_result"
            result_text="$group_col | SUM($target_col)\n$(cat $temp_result)"
            ;;
        "AVG")
            awk -F';' -v gidx="$group_idx" -v tidx="$target_idx" '{sum[$gidx]+=$tidx; count[$gidx]++} END {for(val in sum) print val " | " sum[val]/count[val]}' "$table_file" | sort > "$temp_result"
            result_text="$group_col | AVG($target_col)\n$(cat $temp_result)"
            ;;
        "MIN")
            awk -F';' -v gidx="$group_idx" -v tidx="$target_idx" '{if(!($gidx in min) || $tidx<min[$gidx]) min[$gidx]=$tidx} END {for(val in min) print val " | " min[val]}' "$table_file" | sort > "$temp_result"
            result_text="$group_col | MIN($target_col)\n$(cat $temp_result)"
            ;;
        "MAX")
            awk -F';' -v gidx="$group_idx" -v tidx="$target_idx" '{if(!($gidx in max) || $tidx>max[$gidx]) max[$gidx]=$tidx} END {for(val in max) print val " | " max[val]}' "$table_file" | sort > "$temp_result"
            result_text="$group_col | MAX($target_col)\n$(cat $temp_result)"
            ;;
    esac

    zenity --text-info --width=600 --height=400 \
        --title="📊 GROUP BY Results" \
        --filename="$temp_result"

    rm -f "$temp_result"
}

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    Aggregate_Menu
fi
