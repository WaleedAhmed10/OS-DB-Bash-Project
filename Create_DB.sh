#!/bin/bash

source components.sh
source Logger.sh

function create_data_base {
while true; do
    db_name=$(zenity --entry --width=500 --height=150 \
      --title="🗄️ Create New Database" \
      --text="<b>Enter Database Name:</b>\n\nRules:\n• No special characters\n• Cannot start with numbers\n• Case insensitive")
    
    if [ $? -eq 1 ]; then
      log_info "Database creation cancelled"
      DBmenu
    fi
    
    db_namez=$(echo "$db_name" | awk '{print tolower($0)}')
    
    rtrn=$(check_for_empty_string $db_namez)
    if [ "$rtrn" == false ]; then
        rtrn=$(check_if_dir_exists $db_namez)
        if [ "$rtrn" == true ]; then 
            zenity --error --width=400 --height=150 \
                --text="❌ <b>Database Already Exists</b>\n\nA database named '$db_namez' already exists.\nPlease choose a different name."
            log_error "Database creation failed: $db_namez already exists" "Create_DB"
        else
            rtrn=$(check_if_name_starts_with_number $db_namez)
            if [ "$rtrn" == true ]; then
                zenity --error --width=400 --height=150 \
                    --text="❌ <b>Invalid Name</b>\n\nDatabase name cannot start with numbers."
                log_error "Database creation failed: $db_namez starts with number" "Create_DB"
            else
                rtrn=$(check_special_char $db_namez)
                if [ "$rtrn" == true ]; then
                    zenity --error --width=400 --height=150 \
                        --text="❌ <b>Invalid Characters</b>\n\nDatabase name contains special characters.\nPlease use only letters, numbers, and underscores."
                    log_error "Database creation failed: $db_namez contains special characters" "Create_DB"
                else
                    mkdir -p "Databases/$db_namez"
                    zenity --info --width=500 --height=150 \
                        --title="✅ Success" \
                        --text="<b>Database created successfully!</b>\n\nDatabase: <b>$db_namez</b>\nLocation: Databases/$db_namez"
                    
                    log_db_operation "CREATE" "$db_namez" "Database created successfully"
                    log_info "Database '$db_namez' created by user $CURRENT_USER"
                    break  
                fi
            fi
        fi
    else
        zenity --error --width=400 --height=150 \
            --text="❌ <b>Empty Name</b>\n\nDatabase name cannot be empty.\nPlease enter a valid name."
        log_error "Database creation failed: empty name" "Create_DB"
    fi
done
}

create_data_base
