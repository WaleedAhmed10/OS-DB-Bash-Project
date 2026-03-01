#!/bin/bash


USER_DB_FILE="Databases/.users"
CURRENT_USER=""
CURRENT_USER_ROLE=""
SESSION_FILE="/tmp/dbms_session_$$"

function init_user_system() {
    if [ ! -f "$USER_DB_FILE" ]; then
        mkdir -p "Databases"
        touch "$USER_DB_FILE"
        echo "Waleed:$(echo -n 'Admin123' | md5sum | cut -d' ' -f1):admin" > "$USER_DB_FILE"
    fi
}

function hash_password() {
    echo -n "$1" | md5sum | cut -d' ' -f1
}

function user_login() {
    init_user_system
    
    if [ -f "$SESSION_FILE" ]; then
        CURRENT_USER=$(cat "$SESSION_FILE" | cut -d':' -f1)
        CURRENT_USER_ROLE=$(cat "$SESSION_FILE" | cut -d':' -f2)
        return 0
    fi
    
    attempts=0
    max_attempts=3
    
    while [ $attempts -lt $max_attempts ]; do
        credentials=$(zenity --forms --width=400 --height=250 \
            --title="🔐 DBMS Login" \
            --text="Please enter your credentials:" \
            --add-entry="Username" \
            --add-password="Password")
        
        if [ $? -eq 1 ]; then
            zenity --info --width=400 --height=150 \
                --text="Login cancelled. Exiting..."
            exit 0
        fi
        
        username=$(echo "$credentials" | cut -d'|' -f1)
        password=$(echo "$credentials" | cut -d'|' -f2)
        
        if [ -z "$username" ] || [ -z "$password" ]; then
            zenity --error --width=400 --height=150 \
                --text="Username and password cannot be empty."
            ((attempts++))
            continue
        fi
        
        hashed_pw=$(hash_password "$password")
        
        user_line=$(grep "^$username:" "$USER_DB_FILE")
        
        if [ -n "$user_line" ]; then
            stored_hash=$(echo "$user_line" | cut -d':' -f2)
            role=$(echo "$user_line" | cut -d':' -f3)
            
            if [ "$hashed_pw" == "$stored_hash" ]; then
                CURRENT_USER="$username"
                CURRENT_USER_ROLE="$role"
                echo "$username:$role" > "$SESSION_FILE"
                
                zenity --info --width=400 --height=150 \
                    --title="✅ Login Successful" \
                    --text="Welcome, <b>$username</b>!\nRole: <b>$role</b>"
                
                log_action "LOGIN" "$username" "Successful login"
                return 0
            fi
        fi
        
        ((attempts++))
        remaining=$((max_attempts - attempts))
        
        if [ $remaining -gt 0 ]; then
            zenity --error --width=400 --height=150 \
                --text="Invalid username or password.\nAttempts remaining: $remaining"
        fi
    done
    
    zenity --error --width=400 --height=150 \
        --text="Maximum login attempts exceeded. Exiting..."
    exit 1
}

function user_logout() {
    if [ -n "$CURRENT_USER" ]; then
        log_action "LOGOUT" "$CURRENT_USER" "User logged out"
    fi
    
    rm -f "$SESSION_FILE"
    CURRENT_USER=""
    CURRENT_USER_ROLE=""
    
    zenity --info --width=400 --height=150 \
        --text="You have been logged out successfully."
    
    exit 0
}

function create_user() {
    if [ "$CURRENT_USER_ROLE" != "admin" ]; then
        zenity --error --width=400 --height=150 \
            --text="Permission denied. Only administrators can create users."
        return 1
    fi
    
    user_details=$(zenity --forms --width=450 --height=300 \
        --title="👤 Create New User" \
        --text="Enter new user details:" \
        --add-entry="Username" \
        --add-password="Password" \
        --add-password="Confirm Password" \
        --add-combo="Role" --combo-values="user|admin")
    
    if [ $? -eq 1 ]; then
        return
    fi
    
    new_username=$(echo "$user_details" | cut -d'|' -f1)
    new_password=$(echo "$user_details" | cut -d'|' -f2)
    confirm_password=$(echo "$user_details" | cut -d'|' -f3)
    new_role=$(echo "$user_details" | cut -d'|' -f4)
    
    if [ -z "$new_username" ] || [ -z "$new_password" ] || [ -z "$new_role" ]; then
        zenity --error --width=400 --height=150 \
            --text="All fields are required."
        return 1
    fi
    
    if [ "$new_password" != "$confirm_password" ]; then
        zenity --error --width=400 --height=150 \
            --text="Passwords do not match."
        return 1
    fi
    
    if [ ${#new_password} -lt 6 ]; then
        zenity --error --width=400 --height=150 \
            --text="Password must be at least 6 characters long."
        return 1
    fi
    
    if grep -q "^$new_username:" "$USER_DB_FILE"; then
        zenity --error --width=400 --height=150 \
            --text="User '$new_username' already exists."
        return 1
    fi
    
    hashed_pw=$(hash_password "$new_password")
    echo "$new_username:$hashed_pw:$new_role" >> "$USER_DB_FILE"
    
    zenity --info --width=400 --height=150 \
        --title="✅ User Created" \
        --text="User '<b>$new_username</b>' created successfully!\nRole: <b>$new_role</b>"
    
    log_action "CREATE_USER" "$CURRENT_USER" "Created user: $new_username ($new_role)"
}

function delete_user() {
    if [ "$CURRENT_USER_ROLE" != "admin" ]; then
        zenity --error --width=400 --height=150 \
            --text="Permission denied. Only administrators can delete users."
        return 1
    fi
    
    users=$(grep -v "^$CURRENT_USER:" "$USER_DB_FILE" | cut -d':' -f1)
    
    if [ -z "$users" ]; then
        zenity --info --width=400 --height=150 \
            --text="No other users to delete."
        return
    fi
    
    user_to_delete=$(zenity --list --width=400 --height=300 \
        --title="Delete User" \
        --text="Select user to delete:" \
        --column="Username" $users)
    
    if [ $? -eq 1 ] || [ -z "$user_to_delete" ]; then
        return
    fi
    
    zenity --question --width=400 --height=150 \
        --text="Are you sure you want to delete user '<b>$user_to_delete</b>'?"
    
    if [ $? -eq 0 ]; then
        sed -i "/^$user_to_delete:/d" "$USER_DB_FILE"
        
        zenity --info --width=400 --height=150 \
            --text="User '$user_to_delete' deleted successfully."
        
        log_action "DELETE_USER" "$CURRENT_USER" "Deleted user: $user_to_delete"
    fi
}

function list_users() {
    if [ "$CURRENT_USER_ROLE" != "admin" ]; then
        zenity --error --width=400 --height=150 \
            --text="Permission denied. Only administrators can view users."
        return 1
    fi
    
    temp_file="/tmp/users_list_$$.txt"
    > "$temp_file"
    
    echo "Username | Role" > "$temp_file"
    echo "---" >> "$temp_file"
    
    while IFS=: read -r username hash role; do
        echo "$username | $role" >> "$temp_file"
    done < "$USER_DB_FILE"
    
    zenity --text-info --width=500 --height=400 \
        --title="👥 User List" \
        --filename="$temp_file"
    
    rm -f "$temp_file"
}

function change_password() {
    password_details=$(zenity --forms --width=400 --height=250 \
        --title="🔑 Change Password" \
        --text="Change password for: <b>$CURRENT_USER</b>" \
        --add-password="Current Password" \
        --add-password="New Password" \
        --add-password="Confirm New Password")
    
    if [ $? -eq 1 ]; then
        return
    fi
    
    current_pw=$(echo "$password_details" | cut -d'|' -f1)
    new_pw=$(echo "$password_details" | cut -d'|' -f2)
    confirm_pw=$(echo "$password_details" | cut -d'|' -f3)
    
    current_hash=$(hash_password "$current_pw")
    stored_line=$(grep "^$CURRENT_USER:" "$USER_DB_FILE")
    stored_hash=$(echo "$stored_line" | cut -d':' -f2)
    
    if [ "$current_hash" != "$stored_hash" ]; then
        zenity --error --width=400 --height=150 \
            --text="Current password is incorrect."
        return 1
    fi
    
    if [ -z "$new_pw" ] || [ ${#new_pw} -lt 6 ]; then
        zenity --error --width=400 --height=150 \
            --text="New password must be at least 6 characters long."
        return 1
    fi
    
    if [ "$new_pw" != "$confirm_pw" ]; then
        zenity --error --width=400 --height=150 \
            --text="New passwords do not match."
        return 1
    fi
    
    new_hash=$(hash_password "$new_pw")
    sed -i "s/^$CURRENT_USER:.*/$CURRENT_USER:$new_hash:$CURRENT_USER_ROLE/" "$USER_DB_FILE"
    
    zenity --info --width=400 --height=150 \
        --title="✅ Password Changed" \
        --text="Your password has been changed successfully."
    
    log_action "CHANGE_PASSWORD" "$CURRENT_USER" "Password changed"
}

function User_Management_Menu() {
    while true; do
        if [ "$CURRENT_USER_ROLE" == "admin" ]; then
            menu_options=(
                "Create User" "Add a new user"
                "Delete User" "Remove an existing user"
                "List Users" "View all users"
                "Change Password" "Change your password"
                "Logout" "Logout from system"
                "Back" "Return to main menu"
            )
        else
            menu_options=(
                "Change Password" "Change your password"
                "Logout" "Logout from system"
                "Back" "Return to main menu"
            )
        fi
        
        choice=$(zenity --list --width=550 --height=400 \
            --title="👤 User Management - Logged in as: $CURRENT_USER ($CURRENT_USER_ROLE)" \
            --text="Choose an option:" \
            --column="Action" --column="Description" \
            "${menu_options[@]}")
        
        if [ $? -eq 1 ]; then
            return
        fi
        
        case "$choice" in
            "Create User")
                create_user
                ;;
            "Delete User")
                delete_user
                ;;
            "List Users")
                list_users
                ;;
            "Change Password")
                change_password
                ;;
            "Logout")
                user_logout
                ;;
            "Back")
                return
                ;;
        esac
    done
}

function log_action() {
    local action=$1
    local user=$2
    local description=$3
    local timestamp=$(date "+%Y-%m-%d %H:%M:%S")
    
    echo "[$timestamp] USER: $user | ACTION: $action | $description" >> "Databases/.audit.log"
}

function check_permission() {
    local operation=$1
    
    if [ "$CURRENT_USER_ROLE" == "admin" ]; then
        return 0
    fi
    
    case "$operation" in
        "CREATE_DB"|"DROP_DB"|"CREATE_USER"|"DELETE_USER")
            zenity --error --width=400 --height=150 \
                --text="Permission denied. Only administrators can perform this operation."
            return 1
            ;;
        *)
            return 0
            ;;
    esac
}

init_user_system

export -f check_permission log_action
export CURRENT_USER CURRENT_USER_ROLE
