#!/bin/bash


source components.sh

function backup_database() {
    current_dir=$(pwd)
    DB_name=$(basename "$current_dir")
    
    backup_location=$(zenity --file-selection --save --width=600 \
        --title="💾 Save Database Backup" \
        --filename="$DB_name-backup-$(date +%Y%m%d-%H%M%S).tar.gz" \
        --file-filter="Compressed Files (*.tar.gz) | *.tar.gz" \
        --file-filter="All Files | *")
    
    if [ $? -eq 1 ] || [ -z "$backup_location" ]; then
        return
    fi
    
    if [[ ! "$backup_location" =~ \.tar\.gz$ ]]; then
        backup_location="${backup_location}.tar.gz"
    fi
    
    (
        echo "10"; echo "# Preparing"
        sleep 0.5
        
        echo "30"; echo "# Creating backup"
        cd ../..
        tar -czf "$backup_location" "Databases/$DB_name" 2>/dev/null
        
        echo "70"; echo "# Saving metadata"
        
        backup_info="${backup_location%.tar.gz}.info"
        echo "Database: $DB_name" > "$backup_info"
        echo "Backup Date: $(date '+%Y-%m-%d %H:%M:%S')" >> "$backup_info"
        echo "User: ${CURRENT_USER:-system}" >> "$backup_info"
        echo "Tables: $(ls "Databases/$DB_name" | wc -l)" >> "$backup_info"
        
        echo "90"; echo "# Finalizing"
        sleep 0.5
        
        echo "100"; echo "# Complete"
        sleep 0.3
        
    ) | zenity --progress --width=500 --height=150 \
        --title="Creating Backup" \
        --text="Initializing..." \
        --percentage=0 \
        --auto-close
    
    if [ $? -eq 0 ]; then
        backup_size=$(du -h "$backup_location" | cut -f1)
        
        zenity --info --width=500 --height=200 \
            --title="✅ Backup Successful" \
            --text="Database backup created successfully!\n\n<b>Location:</b> $backup_location\n<b>Size:</b> $backup_size\n<b>Database:</b> $DB_name"
        
        log_backup "BACKUP" "$DB_name" "$backup_location"
    else
        zenity --error --width=400 --height=150 \
            --text="Backup operation was cancelled or failed."
    fi
}

function restore_database() {
    backup_file=$(zenity --file-selection --width=600 \
        --title="📂 Select Backup File to Restore" \
        --file-filter="Compressed Files (*.tar.gz) | *.tar.gz" \
        --file-filter="All Files | *")
    
    if [ $? -eq 1 ] || [ -z "$backup_file" ]; then
        return
    fi
    
    if [[ ! "$backup_file" =~ \.tar\.gz$ ]]; then
        zenity --error --width=400 --height=150 \
            --text="Invalid backup file. Please select a .tar.gz file."
        return
    fi
    
    if [ ! -f "$backup_file" ]; then
        zenity --error --width=400 --height=150 \
            --text="Backup file not found."
        return
    fi
    
    backup_info="${backup_file%.tar.gz}.info"
    if [ -f "$backup_info" ]; then
        info_text=$(cat "$backup_info")
        zenity --question --width=500 --height=250 \
            --title="Backup Information" \
            --text="<b>Backup Details:</b>\n\n$info_text\n\nDo you want to proceed with restore?"
        
        if [ $? -ne 0 ]; then
            return
        fi
    else
        zenity --question --width=400 --height=150 \
            --text="Are you sure you want to restore from this backup?\n\n<b>Warning:</b> This will overwrite existing data!"
        
        if [ $? -ne 0 ]; then
            return
        fi
    fi
    
    (
        echo "10"; echo "# Starting restore"
        sleep 0.5
        
        echo "40"; echo "# Extracting backup"
        temp_dir="/tmp/dbms_restore_$$"
        mkdir -p "$temp_dir"
        tar -xzf "$backup_file" -C "$temp_dir" 2>/dev/null
        
        if [ $? -ne 0 ]; then
            echo "100"; echo "# Error extracting backup"
            sleep 1
            rm -rf "$temp_dir"
            exit 1
        fi
        
        echo "60"; echo "# Finding database"
        
        extracted_db=$(ls "$temp_dir/Databases/" | head -n 1)
        
        if [ -z "$extracted_db" ]; then
            echo "100"; echo "# No database found"
            sleep 1
            rm -rf "$temp_dir"
            exit 1
        fi
        
        echo "80"; echo "# Copying database"
        
        if [ -d "Databases/$extracted_db" ]; then
            mv "Databases/$extracted_db" "Databases/${extracted_db}_backup_$(date +%Y%m%d%H%M%S)"
        fi
        
        cp -r "$temp_dir/Databases/$extracted_db" "Databases/"
        
        echo "95"; echo "# Cleaning up"
        rm -rf "$temp_dir"
        
        echo "100"; echo "# Done"
        sleep 0.3
        
    ) | zenity --progress --width=500 --height=150 \
        --title="Restoring Database" \
        --text="Initializing..." \
        --percentage=0 \
        --auto-close
    
    if [ $? -eq 0 ]; then
        zenity --info --width=500 --height=200 \
            --title="✅ Restore Successful" \
            --text="Database restored successfully!\n\n<b>Database:</b> $extracted_db\n\nYou can now connect to the restored database."
        
        log_backup "RESTORE" "$extracted_db" "$backup_file"
    else
        zenity --error --width=400 --height=150 \
            --text="Restore operation failed. Please check the backup file."
    fi
}

function export_to_sql() {
    current_dir=$(pwd)
    DB_name=$(basename "$current_dir")
    
    export_file=$(zenity --file-selection --save --width=600 \
        --title="📄 Export Database to SQL" \
        --filename="$DB_name-export-$(date +%Y%m%d-%H%M%S).sql" \
        --file-filter="SQL Files (*.sql) | *.sql" \
        --file-filter="All Files | *")
    
    if [ $? -eq 1 ] || [ -z "$export_file" ]; then
        return
    fi
    
    if [[ ! "$export_file" =~ \.sql$ ]]; then
        export_file="${export_file}.sql"
    fi
    
    > "$export_file"
    
    echo "-- Database Export: $DB_name" >> "$export_file"
    echo "-- Export Date: $(date '+%Y-%m-%d %H:%M:%S')" >> "$export_file"
    echo "-- Generated by Bash DBMS" >> "$export_file"
    echo "" >> "$export_file"
    echo "-- Database: $DB_name" >> "$export_file"
    echo "CREATE DATABASE IF NOT EXISTS $DB_name;" >> "$export_file"
    echo "USE $DB_name;" >> "$export_file"
    echo "" >> "$export_file"
    
    local tables=$(ls "../../$DB_name/")
    
    for table in $tables; do
        echo "-- Table: $table" >> "$export_file"
        echo "DROP TABLE IF EXISTS $table;" >> "$export_file"
        
        metadata_file="../../$DB_name/$table/$table.md"
        
        echo "CREATE TABLE $table (" >> "$export_file"
        
        while IFS=: read -r col_name data_type pk unique nullable enum_vals; do
            if [[ "$col_name" != "attribute_name" ]]; then
                echo "  $col_name $data_type," >> "$export_file"
            fi
        done < <(tail -n +4 "$metadata_file")
        
        echo ");" >> "$export_file"
        echo "" >> "$export_file"
        
        table_file="../../$DB_name/$table/$table"
        
        if [ -s "$table_file" ]; then
            col_names=$(awk -F: 'NR>3 {printf "%s,", $1}' "$metadata_file" | sed 's/,$//')
            
            echo "-- Data for table: $table" >> "$export_file"
            
            while IFS= read -r row; do
                values=$(echo "$row" | sed "s/;/', '/g")
                echo "INSERT INTO $table ($col_names) VALUES ('$values');" >> "$export_file"
            done < "$table_file"
            
            echo "" >> "$export_file"
        fi
    done
    
    export_size=$(du -h "$export_file" | cut -f1)
    
    zenity --info --width=500 --height=200 \
        --title="✅ Export Successful" \
        --text="Database exported to SQL successfully!\n\n<b>Location:</b> $export_file\n<b>Size:</b> $export_size\n<b>Database:</b> $DB_name"
    
    log_backup "EXPORT_SQL" "$DB_name" "$export_file"
}

function Backup_Restore_Menu() {
    current_dir=$(pwd)
    DB_name=$(basename "$current_dir")
    
    while true; do
        choice=$(zenity --list --width=600 --height=400 \
            --title="💾 Backup & Restore - $DB_name.db" \
            --text="Choose an option:" \
            --column="Action" --column="Description" \
            "Backup Database" "Create a compressed backup" \
            "Restore Database" "Restore from backup file" \
            "Export to SQL" "Export database as SQL script" \
            "View Backup History" "Show backup/restore logs" \
            "Back" "Return to main menu")
        
        if [ $? -eq 1 ]; then
            Menu_Table "$DB_name"
            return
        fi
        
        case "$choice" in
            "Backup Database")
                backup_database
                ;;
            "Restore Database")
                restore_database
                ;;
            "Export to SQL")
                export_to_sql
                ;;
            "View Backup History")
                view_backup_history
                ;;
            "Back")
                Menu_Table "$DB_name"
                return
                ;;
        esac
    done
}

function view_backup_history() {
    backup_log="Databases/.backup.log"
    
    if [ ! -f "$backup_log" ] || [ ! -s "$backup_log" ]; then
        zenity --info --width=400 --height=150 \
            --text="No backup history available."
        return
    fi
    
    zenity --text-info --width=800 --height=500 \
        --title="📋 Backup History" \
        --filename="$backup_log"
}

function log_backup() {
    local operation=$1
    local database=$2
    local location=$3
    local timestamp=$(date "+%Y-%m-%d %H:%M:%S")
    
    echo "[$timestamp] $operation | Database: $database | Location: $location" >> "Databases/.backup.log"
}

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    Backup_Restore_Menu
fi
