#!/bin/bash


source components.sh

function Join_Menu() {
    current_dir=$(pwd)
    DB_name=$(basename "$current_dir")
    local Tables_list=$(ls "$current_dir/")
    
    table1=$(zenity --list --width=400 --height=300 \
        --title="🔗 JOIN Tables - Step 1/3" \
        --text="Select FIRST table (LEFT table):" \
        --column="📊 Tables" $Tables_list)
    
    if [ $? -eq 1 ]; then
        Menu_Table $DB_name
    fi
    
    table2=$(zenity --list --width=400 --height=300 \
        --title="🔗 JOIN Tables - Step 2/3" \
        --text="Select SECOND table (RIGHT table):" \
        --column="📊 Tables" $Tables_list)
    
    if [ $? -eq 1 ]; then
        Join_Menu
    fi
    
    if [ "$table1" == "$table2" ]; then
        zenity --error --width=400 --height=150 \
            --text="Cannot JOIN a table with itself. Please select different tables."
        Join_Menu
    fi
    
    join_type=$(zenity --list --width=400 --height=250 \
        --title="🔗 JOIN Tables - Step 3/3" \
        --text="Select JOIN type:" \
        --column="Join Type" --column="Description" \
        "INNER JOIN" "Returns matching records from both tables" \
        "LEFT JOIN" "Returns all from left table, matching from right")
    
    if [ $? -eq 1 ]; then
        Join_Menu
    fi
    
    case "$join_type" in
        "INNER JOIN")
            perform_inner_join "$table1" "$table2" "$DB_name"
            ;;
        "LEFT JOIN")
            perform_left_join "$table1" "$table2" "$DB_name"
            ;;
    esac
    
    Join_Menu
}

function get_table_columns() {
    local table=$1
    local DB_name=$2
    local metadata_file="../../$DB_name/$table/$table.md"
    
    awk -F: 'NR>3 {print $1}' "$metadata_file"
}

function perform_inner_join() {
    local table1=$1
    local table2=$2
    local DB_name=$3
    
    local table1_file="../../$DB_name/$table1/$table1"
    local table2_file="../../$DB_name/$table2/$table2"
    local metadata1="../../$DB_name/$table1/$table1.md"
    local metadata2="../../$DB_name/$table2/$table2.md"
    
    local cols1=$(get_table_columns "$table1" "$DB_name")
    local cols2=$(get_table_columns "$table2" "$DB_name")
    
    join_col1=$(zenity --list --width=400 --height=300 \
        --title="Select JOIN Column from $table1" \
        --text="Choose column from first table:" \
        --column="📊 Columns" $cols1)
    
    if [ $? -eq 1 ]; then
        return
    fi
    
    join_col2=$(zenity --list --width=400 --height=300 \
        --title="Select JOIN Column from $table2" \
        --text="Choose column from second table:" \
        --column="📊 Columns" $cols2)
    
    if [ $? -eq 1 ]; then
        return
    fi
    
    local idx1=$(awk -F: -v col="$join_col1" 'NR>3 && $1==col {print NR-3}' "$metadata1")
    local idx2=$(awk -F: -v col="$join_col2" 'NR>3 && $1==col {print NR-3}' "$metadata2")
    
    local temp_result="/tmp/join_result_$$.txt"
    > "$temp_result"
    
    local header1=$(awk -F: 'NR>3 {printf "%s | ", "'$table1'." $1}' "$metadata1" | sed 's/ | $//')
    local header2=$(awk -F: 'NR>3 {printf "%s | ", "'$table2'." $1}' "$metadata2" | sed 's/ | $//')
    echo "$header1 | $header2" > "$temp_result"
    echo "---" >> "$temp_result"
    
    while IFS= read -r row1; do
        local val1=$(echo "$row1" | awk -F';' -v idx="$idx1" '{print $idx}')
        
        while IFS= read -r row2; do
            local val2=$(echo "$row2" | awk -F';' -v idx="$idx2" '{print $idx}')
            
            if [ "$val1" == "$val2" ]; then
                local formatted_row1=$(echo "$row1" | sed 's/;/ | /g')
                local formatted_row2=$(echo "$row2" | sed 's/;/ | /g')
                echo "$formatted_row1 | $formatted_row2" >> "$temp_result"
            fi
        done < "$table2_file"
    done < "$table1_file"
    
    local count=$(($(wc -l < "$temp_result") - 2))
    
    if [ $count -eq 0 ]; then
        zenity --info --width=400 --height=150 \
            --title="INNER JOIN Result" \
            --text="No matching records found.\n\nJoin condition: $table1.$join_col1 = $table2.$join_col2"
    else
        zenity --text-info --width=900 --height=500 \
            --title="🔗 INNER JOIN: $table1 ⋈ $table2 ($count records)" \
            --filename="$temp_result"
    fi
    
    rm -f "$temp_result"
}

function perform_left_join() {
    local table1=$1
    local table2=$2
    local DB_name=$3
    
    local table1_file="../../$DB_name/$table1/$table1"
    local table2_file="../../$DB_name/$table2/$table2"
    local metadata1="../../$DB_name/$table1/$table1.md"
    local metadata2="../../$DB_name/$table2/$table2.md"
    
    local cols1=$(get_table_columns "$table1" "$DB_name")
    local cols2=$(get_table_columns "$table2" "$DB_name")
    
    join_col1=$(zenity --list --width=400 --height=300 \
        --title="Select JOIN Column from $table1" \
        --text="Choose column from first table:" \
        --column="📊 Columns" $cols1)
    
    if [ $? -eq 1 ]; then
        return
    fi
    
    join_col2=$(zenity --list --width=400 --height=300 \
        --title="Select JOIN Column from $table2" \
        --text="Choose column from second table:" \
        --column="📊 Columns" $cols2)
    
    if [ $? -eq 1 ]; then
        return
    fi
    
    local idx1=$(awk -F: -v col="$join_col1" 'NR>3 && $1==col {print NR-3}' "$metadata1")
    local idx2=$(awk -F: -v col="$join_col2" 'NR>3 && $1==col {print NR-3}' "$metadata2")
    
    local col2_count=$(awk -F: 'NR>3' "$metadata2" | wc -l)
    
    local temp_result="/tmp/join_result_$$.txt"
    > "$temp_result"
    
    local header1=$(awk -F: 'NR>3 {printf "%s | ", "'$table1'." $1}' "$metadata1" | sed 's/ | $//')
    local header2=$(awk -F: 'NR>3 {printf "%s | ", "'$table2'." $1}' "$metadata2" | sed 's/ | $//')
    echo "$header1 | $header2" > "$temp_result"
    echo "---" >> "$temp_result"
    
    while IFS= read -r row1; do
        local val1=$(echo "$row1" | awk -F';' -v idx="$idx1" '{print $idx}')
        local matched=0
        
        while IFS= read -r row2; do
            local val2=$(echo "$row2" | awk -F';' -v idx="$idx2" '{print $idx}')
            
            if [ "$val1" == "$val2" ]; then
                local formatted_row1=$(echo "$row1" | sed 's/;/ | /g')
                local formatted_row2=$(echo "$row2" | sed 's/;/ | /g')
                echo "$formatted_row1 | $formatted_row2" >> "$temp_result"
                matched=1
            fi
        done < "$table2_file"
        
        if [ $matched -eq 0 ]; then
            local formatted_row1=$(echo "$row1" | sed 's/;/ | /g')
            local null_padding=$(printf "NULL | %.0s" $(seq 1 $col2_count) | sed 's/ | $//')
            echo "$formatted_row1 | $null_padding" >> "$temp_result"
        fi
    done < "$table1_file"
    
    local count=$(($(wc -l < "$temp_result") - 2))
    
    zenity --text-info --width=900 --height=500 \
        --title="🔗 LEFT JOIN: $table1 ⟕ $table2 ($count records)" \
        --filename="$temp_result"
    
    rm -f "$temp_result"
}

function add_foreign_key() {
    current_dir=$(pwd)
    DB_name=$(basename "$current_dir")
    local Tables_list=$(ls "$current_dir/")
    
    table=$(zenity --list --width=400 --height=300 \
        --title="Add Foreign Key - Select Table" \
        --text="Select table to add foreign key:" \
        --column="📊 Tables" $Tables_list)
    
    if [ $? -eq 1 ]; then
        return
    fi
    
    local metadata_file="../../$DB_name/$table/$table.md"
    local columns=$(get_table_columns "$table" "$DB_name")
    
    fk_column=$(zenity --list --width=400 --height=300 \
        --title="Select Column for Foreign Key" \
        --text="Choose column to make foreign key:" \
        --column="📊 Columns" $columns)
    
    if [ $? -eq 1 ]; then
        return
    fi
    
    ref_table=$(zenity --list --width=400 --height=300 \
        --title="Select Referenced Table" \
        --text="Choose table to reference:" \
        --column="📊 Tables" $Tables_list)
    
    if [ $? -eq 1 ]; then
        return
    fi
    
    local ref_columns=$(get_table_columns "$ref_table" "$DB_name")
    
    ref_column=$(zenity --list --width=400 --height=300 \
        --title="Select Referenced Column" \
        --text="Choose column from $ref_table:" \
        --column="📊 Columns" $ref_columns)
    
    if [ $? -eq 1 ]; then
        return
    fi
    
    echo "FOREIGN_KEY:$fk_column:REFERENCES:$ref_table($ref_column)" >> "$metadata_file"
    
    zenity --info --width=500 --height=150 \
        --title="✅ Foreign Key Added" \
        --text="Foreign key created successfully!\n\n<b>$table.$fk_column</b> REFERENCES <b>$ref_table.$ref_column</b>"
}

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    Join_Menu
fi
