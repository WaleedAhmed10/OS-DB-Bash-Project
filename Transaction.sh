#!/bin/bash


source components.sh

TRANSACTION_DIR="/tmp/dbms_transactions"
TRANSACTION_STATE=""
TRANSACTION_ID=""

function init_transaction_system() {
    mkdir -p "$TRANSACTION_DIR"
}

function is_transaction_active() {
    [ -n "$TRANSACTION_STATE" ] && [ "$TRANSACTION_STATE" == "ACTIVE" ]
}

function begin_transaction() {
    if is_transaction_active; then
        zenity --error --width=400 --height=150 \
            --text="A transaction is already in progress.\nPlease COMMIT or ROLLBACK first."
        return 1
    fi

    TRANSACTION_ID="txn_$(date +%s)_$$"
    TRANSACTION_STATE="ACTIVE"
    
    current_dir=$(pwd)
    DB_name=$(basename "$current_dir")
    
    mkdir -p "$TRANSACTION_DIR/$TRANSACTION_ID"
    echo "$DB_name" > "$TRANSACTION_DIR/$TRANSACTION_ID/db_name"
    echo "$(pwd)" > "$TRANSACTION_DIR/$TRANSACTION_ID/db_path"
    
    cp -r ../../$DB_name "$TRANSACTION_DIR/$TRANSACTION_ID/backup"
    
    zenity --info --width=400 --height=150 \
        --title="✅ Transaction Started" \
        --text="Transaction ID: <b>$TRANSACTION_ID</b>\n\nAll changes will be staged until you COMMIT or ROLLBACK."
    
    export TRANSACTION_STATE TRANSACTION_ID
    
    Transaction_Menu
}

function commit_transaction() {
    if ! is_transaction_active; then
        zenity --error --width=400 --height=150 \
            --text="No active transaction to commit."
        return 1
    fi

    zenity --question --width=400 --height=150 \
        --text="Are you sure you want to COMMIT all changes?\n\nThis action cannot be undone."
    
    if [ $? -ne 0 ]; then
        return
    fi
    
    rm -rf "$TRANSACTION_DIR/$TRANSACTION_ID"
    
    TRANSACTION_STATE=""
    TRANSACTION_ID=""
    
    zenity --info --width=400 --height=150 \
        --title="✅ Transaction Committed" \
        --text="All changes have been successfully committed to the database."
}

function rollback_transaction() {
    if ! is_transaction_active; then
        zenity --error --width=400 --height=150 \
            --text="No active transaction to rollback."
        return 1
    fi

    zenity --question --width=400 --height=150 \
        --text="Are you sure you want to ROLLBACK?\n\nAll changes since BEGIN TRANSACTION will be discarded."
    
    if [ $? -ne 0 ]; then
        return
    fi
    
    DB_name=$(cat "$TRANSACTION_DIR/$TRANSACTION_ID/db_name")
    
    rm -rf "../../$DB_name"
    cp -r "$TRANSACTION_DIR/$TRANSACTION_ID/backup" "../../$DB_name"
    
    rm -rf "$TRANSACTION_DIR/$TRANSACTION_ID"
    
    TRANSACTION_STATE=""
    TRANSACTION_ID=""
    
    zenity --info --width=400 --height=150 \
        --title="↩️ Transaction Rolled Back" \
        --text="All changes have been discarded.\nDatabase restored to state before BEGIN TRANSACTION."
}

function create_savepoint() {
    if ! is_transaction_active; then
        zenity --error --width=400 --height=150 \
            --text="No active transaction. Please BEGIN TRANSACTION first."
        return 1
    fi

    savepoint_name=$(zenity --entry --width=400 --height=150 \
        --title="Create Savepoint" \
        --text="Enter savepoint name:")
    
    if [ $? -ne 0 ] || [ -z "$savepoint_name" ]; then
        return
    fi
    
    DB_name=$(cat "$TRANSACTION_DIR/$TRANSACTION_ID/db_name")
    
    mkdir -p "$TRANSACTION_DIR/$TRANSACTION_ID/savepoints"
    cp -r "../../$DB_name" "$TRANSACTION_DIR/$TRANSACTION_ID/savepoints/$savepoint_name"
    
    zenity --info --width=400 --height=150 \
        --title="✅ Savepoint Created" \
        --text="Savepoint '<b>$savepoint_name</b>' created successfully."
}

function rollback_to_savepoint() {
    if ! is_transaction_active; then
        zenity --error --width=400 --height=150 \
            --text="No active transaction."
        return 1
    fi

    savepoints_dir="$TRANSACTION_DIR/$TRANSACTION_ID/savepoints"
    
    if [ ! -d "$savepoints_dir" ] || [ -z "$(ls -A $savepoints_dir 2>/dev/null)" ]; then
        zenity --error --width=400 --height=150 \
            --text="No savepoints available."
        return 1
    fi
    
    savepoints=$(ls "$savepoints_dir")
    
    savepoint_name=$(zenity --list --width=400 --height=300 \
        --title="Rollback to Savepoint" \
        --text="Select savepoint to rollback to:" \
        --column="Savepoint" $savepoints)
    
    if [ $? -ne 0 ] || [ -z "$savepoint_name" ]; then
        return
    fi
    
    zenity --question --width=400 --height=150 \
        --text="Rollback to savepoint '<b>$savepoint_name</b>'?\n\nChanges after this savepoint will be lost."
    
    if [ $? -ne 0 ]; then
        return
    fi
    
    DB_name=$(cat "$TRANSACTION_DIR/$TRANSACTION_ID/db_name")
    
    rm -rf "../../$DB_name"
    cp -r "$savepoints_dir/$savepoint_name" "../../$DB_name"
    
    zenity --info --width=400 --height=150 \
        --title="↩️ Rolled Back to Savepoint" \
        --text="Database restored to savepoint '<b>$savepoint_name</b>'."
}

function Transaction_Menu() {
    current_dir=$(pwd)
    DB_name=$(basename "$current_dir")
    
    init_transaction_system
    
    while true; do
        if is_transaction_active; then
            status_text="🟢 Transaction ACTIVE (ID: $TRANSACTION_ID)"
            menu_options=(
                "COMMIT" "Save all changes permanently"
                "ROLLBACK" "Discard all changes"
                "Create Savepoint" "Create a restore point"
                "Rollback to Savepoint" "Restore to a savepoint"
                "Execute Operations" "Insert/Update/Delete in transaction"
                "View Transaction Status" "Show transaction details"
                "Exit Transaction Mode" "Return to main menu"
            )
        else
            status_text="⭕ No Active Transaction"
            menu_options=(
                "BEGIN TRANSACTION" "Start a new transaction"
                "Exit" "Return to main menu"
            )
        fi
        
        choice=$(zenity --list --width=600 --height=400 \
            --title="💳 Transaction Manager - $DB_name.db" \
            --text="$status_text\n\nChoose an option:" \
            --column="Action" --column="Description" \
            "${menu_options[@]}")
        
        if [ $? -eq 1 ]; then
            if is_transaction_active; then
                zenity --warning --width=400 --height=150 \
                    --text="Warning: You have an active transaction.\nPlease COMMIT or ROLLBACK before exiting."
                continue
            else
                Menu_Table "$DB_name"
                return
            fi
        fi
        
        case "$choice" in
            "BEGIN TRANSACTION")
                begin_transaction
                ;;
            "COMMIT")
                commit_transaction
                if [ $? -eq 0 ]; then
                    Menu_Table "$DB_name"
                    return
                fi
                ;;
            "ROLLBACK")
                rollback_transaction
                if [ $? -eq 0 ]; then
                    Menu_Table "$DB_name"
                    return
                fi
                ;;
            "Create Savepoint")
                create_savepoint
                ;;
            "Rollback to Savepoint")
                rollback_to_savepoint
                ;;
            "Execute Operations")
                Transaction_Operations_Menu
                ;;
            "View Transaction Status")
                show_transaction_status
                ;;
            "Exit Transaction Mode"|"Exit")
                if is_transaction_active; then
                    zenity --warning --width=400 --height=150 \
                        --text="Please COMMIT or ROLLBACK before exiting."
                else
                    Menu_Table "$DB_name"
                    return
                fi
                ;;
        esac
    done
}

function Transaction_Operations_Menu() {
    if ! is_transaction_active; then
        return
    fi

    operation=$(zenity --list --width=500 --height=300 \
        --title="Transaction Operations" \
        --text="Execute operations within transaction:" \
        --column="Operation" \
        "INSERT Record" \
        "UPDATE Record" \
        "DELETE Record" \
        "Back to Transaction Menu")
    
    if [ $? -eq 1 ]; then
        return
    fi
    
    case "$operation" in
        "INSERT Record")
            source ../../Insert_Table.sh
            ;;
        "UPDATE Record")
            source ../../Update_Table.sh
            ;;
        "DELETE Record")
            source ../../Delete_Data.sh
            ;;
        "Back to Transaction Menu")
            return
            ;;
    esac
    
    Transaction_Operations_Menu
}

function show_transaction_status() {
    if ! is_transaction_active; then
        zenity --info --width=400 --height=150 \
            --text="No active transaction."
        return
    fi
    
    DB_name=$(cat "$TRANSACTION_DIR/$TRANSACTION_ID/db_name")
    savepoint_count=$(ls "$TRANSACTION_DIR/$TRANSACTION_ID/savepoints" 2>/dev/null | wc -l)
    
    status_info="Transaction Status\n\n"
    status_info+="Transaction ID: <b>$TRANSACTION_ID</b>\n"
    status_info+="Database: <b>$DB_name</b>\n"
    status_info+="Status: <b>ACTIVE</b>\n"
    status_info+="Savepoints: <b>$savepoint_count</b>\n"
    
    zenity --info --width=500 --height=250 \
        --title="Transaction Status" \
        --text="$status_info"
}

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    Transaction_Menu
fi
