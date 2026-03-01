#!/bin/bash


LOG_FILE="Databases/dbms.log"
ERROR_LOG="Databases/error.log"
QUERY_LOG="Databases/query.log"

function init_logger() {
    mkdir -p "Databases"
    touch "$LOG_FILE" "$ERROR_LOG" "$QUERY_LOG"
}

function log_info() {
    local message=$1
    local user=${CURRENT_USER:-"system"}
    local timestamp=$(date "+%Y-%m-%d %H:%M:%S")
    
    echo "[$timestamp] [INFO] [User: $user] $message" >> "$LOG_FILE"
}

function log_error() {
    local error_message=$1
    local context=$2
    local user=${CURRENT_USER:-"system"}
    local timestamp=$(date "+%Y-%m-%d %H:%M:%S")
    
    echo "[$timestamp] [ERROR] [User: $user] [Context: $context] $error_message" >> "$ERROR_LOG"
    echo "[$timestamp] [ERROR] [User: $user] $error_message" >> "$LOG_FILE"
}

function log_warning() {
    local message=$1
    local user=${CURRENT_USER:-"system"}
    local timestamp=$(date "+%Y-%m-%d %H:%M:%S")
    
    echo "[$timestamp] [WARNING] [User: $user] $message" >> "$LOG_FILE"
}

function log_query() {
    local query_type=$1
    local table=$2
    local details=$3
    local user=${CURRENT_USER:-"system"}
    local timestamp=$(date "+%Y-%m-%d %H:%M:%S")
    
    echo "[$timestamp] [QUERY] [User: $user] [Type: $query_type] [Table: $table] $details" >> "$QUERY_LOG"
}

function log_db_operation() {
    local operation=$1
    local database=$2
    local details=$3
    local user=${CURRENT_USER:-"system"}
    local timestamp=$(date "+%Y-%m-%d %H:%M:%S")
    
    echo "[$timestamp] [DB_OP] [User: $user] [Operation: $operation] [Database: $database] $details" >> "$LOG_FILE"
}

function View_Logs_Menu() {
    while true; do
        log_choice=$(zenity --list --width=500 --height=350 \
            --title="📋 System Logs" \
            --text="Choose log type to view:" \
            --column="Log Type" --column="Description" \
            "General Log" "All system operations" \
            "Error Log" "Errors and failures" \
            "Query Log" "Database queries" \
            "User Audit Log" "User authentication events" \
            "Backup Log" "Backup and restore operations" \
            "Clear Logs" "Delete all log files" \
            "Back" "Return to main menu")
        
        if [ $? -eq 1 ]; then
            return
        fi
        
        case "$log_choice" in
            "General Log")
                if [ -f "$LOG_FILE" ] && [ -s "$LOG_FILE" ]; then
                    zenity --text-info --width=1000 --height=600 \
                        --title="📋 General Log" \
                        --filename="$LOG_FILE"
                else
                    zenity --info --text="General log is empty."
                fi
                ;;
            "Error Log")
                if [ -f "$ERROR_LOG" ] && [ -s "$ERROR_LOG" ]; then
                    zenity --text-info --width=1000 --height=600 \
                        --title="❌ Error Log" \
                        --filename="$ERROR_LOG"
                else
                    zenity --info --text="Error log is empty."
                fi
                ;;
            "Query Log")
                if [ -f "$QUERY_LOG" ] && [ -s "$QUERY_LOG" ]; then
                    zenity --text-info --width=1000 --height=600 \
                        --title="🔍 Query Log" \
                        --filename="$QUERY_LOG"
                else
                    zenity --info --text="Query log is empty."
                fi
                ;;
            "User Audit Log")
                if [ -f "Databases/.audit.log" ] && [ -s "Databases/.audit.log" ]; then
                    zenity --text-info --width=1000 --height=600 \
                        --title="👤 User Audit Log" \
                        --filename="Databases/.audit.log"
                else
                    zenity --info --text="User audit log is empty."
                fi
                ;;
            "Backup Log")
                if [ -f "Databases/.backup.log" ] && [ -s "Databases/.backup.log" ]; then
                    zenity --text-info --width=1000 --height=600 \
                        --title="💾 Backup Log" \
                        --filename="Databases/.backup.log"
                else
                    zenity --info --text="Backup log is empty."
                fi
                ;;
            "Clear Logs")
                zenity --question --width=400 --height=150 \
                    --text="Are you sure you want to clear all logs?\nThis action cannot be undone."
                
                if [ $? -eq 0 ]; then
                    > "$LOG_FILE"
                    > "$ERROR_LOG"
                    > "$QUERY_LOG"
                    > "Databases/.audit.log"
                    > "Databases/.backup.log"
                    
                    zenity --info --width=400 --height=150 \
                        --text="All logs have been cleared."
                    
                    log_info "All logs cleared"
                fi
                ;;
            "Back")
                return
                ;;
        esac
    done
}

function get_log_stats() {
    init_logger
    
    local total_entries=$(wc -l < "$LOG_FILE" 2>/dev/null || echo 0)
    local error_count=$(wc -l < "$ERROR_LOG" 2>/dev/null || echo 0)
    local query_count=$(wc -l < "$QUERY_LOG" 2>/dev/null || echo 0)
    
    local stats="📊 Log Statistics\n\n"
    stats+="Total Operations: <b>$total_entries</b>\n"
    stats+="Errors: <b>$error_count</b>\n"
    stats+="Queries: <b>$query_count</b>\n"
    
    if [ -f "$LOG_FILE" ] && [ -s "$LOG_FILE" ]; then
        local last_entry=$(tail -n 1 "$LOG_FILE")
        stats+="\nLast Activity:\n<small>$last_entry</small>"
    fi
    
    zenity --info --width=500 --height=250 \
        --title="Log Statistics" \
        --text="$stats"
}

function export_logs() {
    export_file=$(zenity --file-selection --save --width=600 \
        --title="Export Logs" \
        --filename="dbms-logs-$(date +%Y%m%d-%H%M%S).tar.gz")
    
    if [ $? -eq 1 ] || [ -z "$export_file" ]; then
        return
    fi
    
    tar -czf "$export_file" "$LOG_FILE" "$ERROR_LOG" "$QUERY_LOG" "Databases/.audit.log" "Databases/.backup.log" 2>/dev/null
    
    if [ $? -eq 0 ]; then
        zenity --info --width=400 --height=150 \
            --text="Logs exported successfully to:\n$export_file"
    else
        zenity --error --width=400 --height=150 \
            --text="Failed to export logs."
    fi
}

init_logger

export -f log_info log_error log_warning log_query log_db_operation

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    View_Logs_Menu
fi
