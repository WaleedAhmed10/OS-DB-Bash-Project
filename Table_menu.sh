#!/bin/bash

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/Logger.sh"

function Menu_Table() {
    DB_name=$1
    log_info "Connected to database: $DB_name"
    
    while true; do
        selected_table=$(zenity  --list --width=700 --height=600 \
            --title="📊 Database: $DB_name - User: $CURRENT_USER" \
            --text="<b>Database Operations Menu</b>\n\nChoose an operation:" \
            --column="📋 Operation" --column="Description" \
            "Create Table" "Create a new table" \
            "List Tables" "View all tables in database" \
            "Drop Table" "Delete a table permanently" \
            "Insert Records" "Add new records to table" \
            "Select Query" "Query and view table data" \
            "Update Records" "Modify existing records" \
            "Delete Records" "Remove records from table" \
            "Advanced Queries" "SQL-like WHERE queries" \
            "Aggregate Functions" "COUNT, SUM, AVG, MIN, MAX, GROUP BY" \
            "JOIN Tables" "INNER JOIN and LEFT JOIN operations" \
            "Transactions" "BEGIN, COMMIT, ROLLBACK support" \
            "Backup Database" "Create database backup" \
            "Export to SQL" "Export database as SQL file" \
            "Database Info" "View database statistics" \
            "Disconnect" "Return to main menu")
        
        if [ $? -eq 1 ]; then
            cd ../..
            log_info "Disconnected from database: $DB_name"
            DBmenu
            return
        fi
        
        case "$selected_table" in
            "Create Table" )
                log_info "Creating table in $DB_name"
                source "$SCRIPT_DIR/Create_Table.sh" $DB_name
                ;;
            "List Tables" )
                log_info "Listing tables in $DB_name"
                source "$SCRIPT_DIR/List_Tables.sh"
                ;;
            "Drop Table" )
                log_warning "Attempting to drop table in $DB_name"
                source "$SCRIPT_DIR/Drop_Table.sh"
                ;;
            "Insert Records" )
                log_query "INSERT" "$DB_name" "User initiated insert operation"
                source "$SCRIPT_DIR/Insert_Table.sh"
                ;;
            "Select Query" )
                log_query "SELECT" "$DB_name" "User initiated select query"
                source "$SCRIPT_DIR/Select_Table.sh"
                ;;
            "Update Records" )
                log_query "UPDATE" "$DB_name" "User initiated update operation"
                source "$SCRIPT_DIR/Update_Table.sh"
                ;;
            "Delete Records" )
                log_query "DELETE" "$DB_name" "User initiated delete operation"
                source "$SCRIPT_DIR/Delete_Data.sh"
                ;;
            "Advanced Queries" )
                log_query "ADVANCED" "$DB_name" "User using advanced query features"
                show_advanced_query_help
                ;;
            "Aggregate Functions" )
                log_query "AGGREGATE" "$DB_name" "User using aggregate functions"
                source "$SCRIPT_DIR/Aggregate.sh"
                Aggregate_Menu
                ;;
            "JOIN Tables" )
                log_query "JOIN" "$DB_name" "User performing JOIN operation"
                source "$SCRIPT_DIR/Join_Tables.sh"
                Join_Menu
                ;;
            "Transactions" )
                log_info "Transaction mode activated for $DB_name"
                source "$SCRIPT_DIR/Transaction.sh"
                Transaction_Menu
                ;;
            "Backup Database" )
                log_info "Backing up database: $DB_name"
                source "$SCRIPT_DIR/Backup.sh"
                backup_database
                ;;
            "Export to SQL" )
                log_info "Exporting database to SQL: $DB_name"
                source "$SCRIPT_DIR/Backup.sh"
                export_to_sql
                ;;
            "Database Info" )
                show_database_info "$DB_name"
                ;;
            "Disconnect" )
                cd ../..
                log_info "Disconnected from database: $DB_name"
                DBmenu
                return
                ;;
            *)
                zenity --error --width=400 --height=150 \
                    --text="Invalid choice. Please try again."
                log_error "Invalid menu choice: $selected_table" "Table Menu"
                ;;
        esac
    done
}

function show_advanced_query_help() {
    help_text="<b>🔍 Advanced Query Syntax Guide</b>\n\n"
    help_text+="<b>WHERE Clause Operators:</b>\n"
    help_text+="• <b>=, !=, &lt;, &gt;, &lt;=, &gt;=</b> - Comparison operators\n"
    help_text+="• <b>AND</b> - Both conditions must be true\n"
    help_text+="• <b>OR</b> - Either condition can be true\n"
    help_text+="• <b>NOT</b> - Negates a condition\n"
    help_text+="• <b>LIKE</b> - Pattern matching (% = any chars, _ = single char)\n"
    help_text+="• <b>IN</b> - Check if value is in a list\n"
    help_text+="• <b>BETWEEN</b> - Check if value is in a range\n\n"
    help_text+="<b>Examples:</b>\n"
    help_text+="• age > 25 AND city = 'Cairo'\n"
    help_text+="• name LIKE 'A%' OR email LIKE '%@gmail.com'\n"
    help_text+="• salary BETWEEN 3000 AND 5000\n"
    help_text+="• status IN ('active', 'pending', 'approved')\n"
    help_text+="• NOT (age < 18 OR verified = 'no')\n\n"
    help_text+="<b>ORDER BY:</b> Sort results (ASC/DESC)\n"
    help_text+="<b>LIMIT:</b> Limit number of results\n\n"
    help_text+="Use these features in the Select Query menu!"
    
    zenity --info --width=650 --height=600 \
        --title="Advanced Query Help" \
        --text="$help_text"
}

function show_database_info() {
    local db=$1
    local table_count=$(ls -d */ 2>/dev/null | wc -l)
    local total_records=0
    
    for table_dir in */; do
        table_name="${table_dir%/}"
        if [ -f "$table_name/$table_name" ]; then
            records=$(wc -l < "$table_name/$table_name")
            total_records=$((total_records + records))
        fi
    done
    
    db_size=$(du -sh ../../$db 2>/dev/null | cut -f1)
    
    info="📊 <b>Database Information</b>\n\n"
    info+="<b>Database Name:</b> $db\n"
    info+="<b>Tables:</b> $table_count\n"
    info+="<b>Total Records:</b> $total_records\n"
    info+="<b>Database Size:</b> $db_size\n"
    info+="<b>Location:</b> $(pwd)\n\n"
    info+="<b>Connected User:</b> $CURRENT_USER ($CURRENT_USER_ROLE)\n"
    
    if [ $table_count -gt 0 ]; then
        info+="\n<b>Tables in Database:</b>\n"
        for table_dir in */; do
            table_name="${table_dir%/}"
            if [ -f "$table_name/$table_name" ]; then
                records=$(wc -l < "$table_name/$table_name")
                info+="  • $table_name ($records records)\n"
            fi
        done
    fi
    
    zenity --info --width=600 --height=500 \
        --title="Database Information: $db" \
        --text="$info"
}

Menu_Table $1
