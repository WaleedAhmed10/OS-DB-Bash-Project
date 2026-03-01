#!/bin/bash

source Users.sh
source Logger.sh

function DBmenu(){
    if [ -z "$CURRENT_USER" ]; then
        user_login
    fi
    
    log_info "Main menu accessed"
    
    while true; do
    choice=$(zenity --list --width=650 --height=500 \
    --title="🗄️ Professional DBMS - Logged in as: $CURRENT_USER ($CURRENT_USER_ROLE)" \
    --text="<b>Welcome to Advanced Database Management System</b>\n\nChoose an operation:" \
    --column="📋 Operation" --column="Description" \
    "Create Database" "Create a new database" \
    "List Databases" "View all available databases" \
    "Connect to Database" "Open and manage a database" \
    "Drop Database" "Delete a database permanently" \
    "Backup/Restore" "Database backup and restore operations" \
    "User Management" "Manage users and permissions" \
    "View Logs" "View system and query logs" \
    "System Statistics" "View database statistics" \
    "About" "About this DBMS" \
    "Logout" "Logout and exit" \
    )
    
    if [ $? -eq 1 ];then
        zenity --question --width=400 --height=150 \
            --text="Are you sure you want to exit?"
        
        if [ $? -eq 0 ]; then
            log_info "User exited system"
            echo "Thanks $CURRENT_USER, Goodbye!"
            user_logout
        fi
    else
        case $choice in
            "Create Database" )
                if check_permission "CREATE_DB"; then
                    log_info "Attempting to create database"
                    source Create_DB.sh
                fi
                ;;
            "List Databases" )
                log_info "Listing all databases"
                source List_DBs.sh
                ;;
            "Connect to Database" )
                log_info "Connecting to database"
                source Connect_DB.sh
                ;;
            "Drop Database" )
                if check_permission "DROP_DB"; then
                    log_warning "Attempting to drop database"
                    source Drop_DB.sh
                fi
                ;;
            "Backup/Restore" )
                Backup_Restore_Menu_Main
                ;;
            "User Management" )
                User_Management_Menu
                ;;
            "View Logs" )
                View_Logs_Menu
                ;;
            "System Statistics" )
                show_system_stats
                ;;
            "About" )
                show_about
                ;;
            "Logout" )
                user_logout
                ;;
            *)
                zenity --error --width=400 --height=150 \
                    --text="Invalid choice. Please try again."
                log_error "Invalid menu choice: $choice" "Main Menu"
                ;;
        esac
    fi
    
done
}

function Backup_Restore_Menu_Main() {
    choice=$(zenity --list --width=550 --height=350 \
        --title="💾 Backup & Restore" \
        --text="Choose operation:" \
        --column="Action" --column="Description" \
        "Restore Database" "Restore from backup file" \
        "View Backup History" "Show backup/restore logs" \
        "Back" "Return to main menu")
    
    if [ $? -eq 1 ]; then
        return
    fi
    
    case "$choice" in
        "Restore Database")
            source Backup.sh
            restore_database
            ;;
        "View Backup History")
            source Backup.sh
            view_backup_history
            ;;
        "Back")
            return
            ;;
    esac
}

function show_system_stats() {
    db_count=$(ls -d Databases/*/ 2>/dev/null | wc -l)
    
    total_tables=0
    for db in Databases/*/; do
        if [ -d "$db" ]; then
            tables=$(ls "$db" 2>/dev/null | wc -l)
            total_tables=$((total_tables + tables))
        fi
    done
    
    total_logs=$(wc -l < "Databases/dbms.log" 2>/dev/null || echo 0)
    error_count=$(wc -l < "Databases/error.log" 2>/dev/null || echo 0)
    
    stats="📊 <b>System Statistics</b>\n\n"
    stats+="Databases: <b>$db_count</b>\n"
    stats+="Total Tables: <b>$total_tables</b>\n"
    stats+="Total Operations: <b>$total_logs</b>\n"
    stats+="Errors Logged: <b>$error_count</b>\n"
    stats+="\nCurrent User: <b>$CURRENT_USER</b>\n"
    stats+="User Role: <b>$CURRENT_USER_ROLE</b>\n"
    stats+="\nSystem Time: <b>$(date '+%Y-%m-%d %H:%M:%S')</b>"
    
    zenity --info --width=500 --height=350 \
        --title="System Statistics" \
        --text="$stats"
    
    log_info "Viewed system statistics"
}

function show_about() {
    about_text="<b>Professional Database Management System</b>\n\n"
    about_text+="<b>Version:</b> 2.0 - MySQL-like Edition\n"
    about_text+="<b>Developer:</b> Enhanced by AI Assistant\n"
    about_text+="<b>Original Author:</b> Waleed Ahmed\n\n"
    about_text+="<b>✨ Features:</b>\n"
    about_text+="• Advanced SQL-like queries (WHERE, AND, OR, LIKE, IN, BETWEEN)\n"
    about_text+="• Aggregate functions (COUNT, SUM, AVG, MIN, MAX, GROUP BY)\n"
    about_text+="• JOIN operations (INNER JOIN, LEFT JOIN)\n"
    about_text+="• ORDER BY and LIMIT clauses\n"
    about_text+="• Transaction support (BEGIN, COMMIT, ROLLBACK)\n"
    about_text+="• User authentication and authorization\n"
    about_text+="• Database backup and restore\n"
    about_text+="• Comprehensive logging system\n"
    about_text+="• Foreign key constraints\n"
    about_text+="• Multiple data types with validation\n\n"
    about_text+="<b>© 2025 - Built with Bash & Zenity</b>"
    
    zenity --info --width=600 --height=550 \
        --title="About Professional DBMS" \
        --text="$about_text"
}

init_logger

DBmenu
