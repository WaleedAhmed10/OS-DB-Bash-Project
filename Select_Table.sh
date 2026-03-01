#!/bin/bash

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/components.sh"
source "$SCRIPT_DIR/Query_Engine.sh"

function Select_Tb() {
  current_dir=$(pwd)
  DB_name=$(basename "$current_dir")
  local Tables_list=$(ls "$current_dir/")

  selected_tb=$(zenity --list --width=400 --height=300 \
    --title="🔍 SELECT Query - $DB_name.db" \
    --text="Choose a Table:" \
    --column="📊 Tables" $Tables_list)

  if [ $? -eq 1 ]; then
    return
  fi

  table_name=$selected_tb
  table_file="$table_name/$table_name"
  metadata_file="$table_name/$table_name.md"

  if [ ! -s "$table_file" ]; then
    zenity --info --width=400 --height=150 \
      --title="Empty Table" \
      --text="Table '$table_name' has no records."
    Select_Tb
    return
  fi

  column_names=$(awk -F: 'NR>3 {print $1}' "$metadata_file")

  query_option=$(zenity --list --width=500 --height=350 \
    --title="SELECT Options" \
    --text="Choose query type:" \
    --column="Option" --column="Description" \
    "Simple" "Select all or specific columns" \
    "Advanced" "Use WHERE clause with conditions" \
    "Sorted" "ORDER BY with sorting" \
    "Limited" "LIMIT number of results" \
    "Full Query" "WHERE + ORDER BY + LIMIT")

  if [ $? -eq 1 ]; then
    Select_Tb
  fi

  case "$query_option" in
    "Simple")
      perform_simple_select "$table_file" "$metadata_file" "$column_names" "$table_name"
      ;;
    "Advanced")
      perform_advanced_select "$table_file" "$metadata_file" "$column_names" "$table_name"
      ;;
    "Sorted")
      perform_sorted_select "$table_file" "$metadata_file" "$column_names" "$table_name"
      ;;
    "Limited")
      perform_limited_select "$table_file" "$metadata_file" "$column_names" "$table_name"
      ;;
    "Full Query")
      perform_full_query "$table_file" "$metadata_file" "$column_names" "$table_name"
      ;;
  esac

  Select_Tb
}

function perform_simple_select() {
  local table_file=$1
  local metadata_file=$2
  local column_names=$3
  local table_name=$4

  type=$(zenity --list --width=400 --height=200 \
    --title="Select Columns" \
    --text="What do you want to select?" \
    --column="Option" \
    "All Columns (*)" \
    "Specific Columns")

  if [ $? -eq 1 ]; then
    return
  fi

  temp_result="/tmp/select_result_$$.txt"

  if [ "$type" == "All Columns (*)" ]; then
    > "$temp_result"
    echo "$(awk -F: 'NR>3 {printf "%s | ", $1}' "$metadata_file" | sed 's/ | $//')" > "$temp_result"
    echo "---" >> "$temp_result"
    sed 's/;/ | /g' "$table_file" >> "$temp_result"
  else
    selected_cols=$(zenity --list --width=400 --height=400 \
      --title="Select Columns" \
      --text="Choose columns to display (Ctrl+Click for multiple):" \
      --column="Columns" \
      --multiple \
      --separator="," \
      $column_names)

    if [ $? -eq 1 ]; then
      return
    fi

    IFS=',' read -ra COL_ARRAY <<< "$selected_cols"
    indices=()
    for col in "${COL_ARRAY[@]}"; do
      idx=$(awk -F: -v c="$col" 'NR>3 && $1==c {print NR-3}' "$metadata_file")
      indices+=("$idx")
    done

    > "$temp_result"
    echo "$selected_cols" | sed 's/,/ | /g' > "$temp_result"
    echo "---" >> "$temp_result"

    while IFS= read -r row; do
      output=""
      for idx in "${indices[@]}"; do
        val=$(echo "$row" | awk -F';' -v i="$idx" '{print $i}')
        output+="$val | "
      done
      echo "${output% | }" >> "$temp_result"
    done < "$table_file"
  fi

  record_count=$(($(wc -l < "$temp_result") - 2))
  zenity --text-info --width=900 --height=500 \
    --title="📊 SELECT Results from $table_name ($record_count records)" \
    --filename="$temp_result"

  rm -f "$temp_result"
}

function perform_advanced_select() {
  local table_file=$1
  local metadata_file=$2
  local column_names=$3
  local table_name=$4

  where_clause=$(build_where_query "$table_file")

  if [ $? -eq 1 ]; then
    return
  fi

  temp_filtered="/tmp/filtered_$$.txt"
  parse_where_clause "$table_file" "$where_clause" "$temp_filtered"

  temp_result="/tmp/select_result_$$.txt"
  > "$temp_result"
  echo "$(awk -F: 'NR>3 {printf "%s | ", $1}' "$metadata_file" | sed 's/ | $//')" > "$temp_result"
  echo "---" >> "$temp_result"
  sed 's/;/ | /g' "$temp_filtered" >> "$temp_result"

  record_count=$(($(wc -l < "$temp_result") - 2))

  if [ $record_count -eq 0 ]; then
    zenity --info --width=400 --height=150 \
      --text="No records match the WHERE condition."
  else
    zenity --text-info --width=900 --height=500 \
      --title="📊 SELECT with WHERE from $table_name ($record_count records)" \
      --filename="$temp_result"
  fi

  rm -f "$temp_filtered" "$temp_result"
}

function perform_sorted_select() {
  local table_file=$1
  local metadata_file=$2
  local column_names=$3
  local table_name=$4

  sort_col=$(zenity --list --width=400 --height=400 \
    --title="ORDER BY Column" \
    --text="Choose column to sort by:" \
    --column="Columns" $column_names)

  if [ $? -eq 1 ]; then
    return
  fi

  sort_order=$(zenity --list --width=400 --height=200 \
    --title="Sort Order" \
    --text="Choose sorting order:" \
    --column="Order" \
    "ASC (Ascending)" \
    "DESC (Descending)")

  if [ $? -eq 1 ]; then
    return
  fi

  col_idx=$(awk -F: -v c="$sort_col" 'NR>3 && $1==c {print NR-3}' "$metadata_file")

  temp_sorted="/tmp/sorted_$$.txt"

  if [[ "$sort_order" == "ASC"* ]]; then
    sort -t';' -k${col_idx},${col_idx}n "$table_file" > "$temp_sorted"
  else
    sort -t';' -k${col_idx},${col_idx}nr "$table_file" > "$temp_sorted"
  fi

  temp_result="/tmp/select_result_$$.txt"
  > "$temp_result"
  echo "$(awk -F: 'NR>3 {printf "%s | ", $1}' "$metadata_file" | sed 's/ | $//')" > "$temp_result"
  echo "---" >> "$temp_result"
  sed 's/;/ | /g' "$temp_sorted" >> "$temp_result"

  record_count=$(($(wc -l < "$temp_result") - 2))
  order_text=$(echo "$sort_order" | cut -d' ' -f1)

  zenity --text-info --width=900 --height=500 \
    --title="📊 SELECT ORDER BY $sort_col $order_text ($record_count records)" \
    --filename="$temp_result"

  rm -f "$temp_sorted" "$temp_result"
}

function perform_limited_select() {
  local table_file=$1
  local metadata_file=$2
  local column_names=$3
  local table_name=$4

  limit=$(zenity --entry --width=400 --height=150 \
    --title="LIMIT Records" \
    --text="Enter number of records to display:")

  if [ $? -eq 1 ]; then
    return
  fi

  if ! [[ "$limit" =~ ^[0-9]+$ ]]; then
    zenity --error --text="Invalid number. Please enter a positive integer."
    return
  fi

  temp_result="/tmp/select_result_$$.txt"
  > "$temp_result"
  echo "$(awk -F: 'NR>3 {printf "%s | ", $1}' "$metadata_file" | sed 's/ | $//')" > "$temp_result"
  echo "---" >> "$temp_result"
  head -n "$limit" "$table_file" | sed 's/;/ | /g' >> "$temp_result"

  record_count=$(($(wc -l < "$temp_result") - 2))

  zenity --text-info --width=900 --height=500 \
    --title="📊 SELECT LIMIT $limit from $table_name ($record_count records)" \
    --filename="$temp_result"

  rm -f "$temp_result"
}

function perform_full_query() {
  local table_file=$1
  local metadata_file=$2
  local column_names=$3
  local table_name=$4

  zenity --question --width=400 --height=150 \
    --text="Do you want to add a WHERE condition?"

  use_where=$?
  temp_filtered="$table_file"

  if [ $use_where -eq 0 ]; then
    where_clause=$(build_where_query "$table_file")
    if [ $? -eq 0 ]; then
      temp_filtered="/tmp/filtered_$$.txt"
      parse_where_clause "$table_file" "$where_clause" "$temp_filtered"
    fi
  fi

  zenity --question --width=400 --height=150 \
    --text="Do you want to sort the results (ORDER BY)?"

  use_order=$?
  temp_sorted="$temp_filtered"

  if [ $use_order -eq 0 ]; then
    sort_col=$(zenity --list --width=400 --height=400 \
      --title="ORDER BY Column" \
      --text="Choose column to sort by:" \
      --column="Columns" $column_names)

    if [ $? -eq 0 ]; then
      sort_order=$(zenity --list --width=400 --height=200 \
        --title="Sort Order" \
        --text="Choose sorting order:" \
        --column="Order" \
        "ASC (Ascending)" \
        "DESC (Descending)")

      if [ $? -eq 0 ]; then
        col_idx=$(awk -F: -v c="$sort_col" 'NR>3 && $1==c {print NR-3}' "$metadata_file")
        temp_sorted="/tmp/sorted_$$.txt"

        if [[ "$sort_order" == "ASC"* ]]; then
          sort -t';' -k${col_idx},${col_idx}n "$temp_filtered" > "$temp_sorted"
        else
          sort -t';' -k${col_idx},${col_idx}nr "$temp_filtered" > "$temp_sorted"
        fi
      fi
    fi
  fi

  zenity --question --width=400 --height=150 \
    --text="Do you want to limit the number of results (LIMIT)?"

  use_limit=$?
  temp_limited="$temp_sorted"

  if [ $use_limit -eq 0 ]; then
    limit=$(zenity --entry --width=400 --height=150 \
      --title="LIMIT Records" \
      --text="Enter number of records to display:")

    if [ $? -eq 0 ] && [[ "$limit" =~ ^[0-9]+$ ]]; then
      temp_limited="/tmp/limited_$$.txt"
      head -n "$limit" "$temp_sorted" > "$temp_limited"
    fi
  fi

  temp_result="/tmp/select_result_$$.txt"
  > "$temp_result"
  echo "$(awk -F: 'NR>3 {printf "%s | ", $1}' "$metadata_file" | sed 's/ | $//')" > "$temp_result"
  echo "---" >> "$temp_result"
  sed 's/;/ | /g' "$temp_limited" >> "$temp_result"

  record_count=$(($(wc -l < "$temp_result") - 2))

  zenity --text-info --width=900 --height=500 \
    --title="📊 Full Query Results from $table_name ($record_count records)" \
    --filename="$temp_result"

  [ "$temp_filtered" != "$table_file" ] && rm -f "$temp_filtered"
  [ "$temp_sorted" != "$temp_filtered" ] && rm -f "$temp_sorted"
  [ "$temp_limited" != "$temp_sorted" ] && rm -f "$temp_limited"
  rm -f "$temp_result"
}

Select_Tb