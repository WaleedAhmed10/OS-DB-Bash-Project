#!/bin/bash

echo "╔════════════════════════════════════════════════════════════╗"
echo "║   Professional Database Management System - Quick Setup    ║"
echo "║                    Version 2.0                             ║"
echo "╚════════════════════════════════════════════════════════════╝"
echo ""

if ! command -v zenity &> /dev/null; then
    echo "❌ Zenity is not installed!"
    echo ""
    echo "Please install Zenity:"
    echo "  Ubuntu/Debian: sudo apt-get install zenity"
    echo "  Fedora/CentOS: sudo dnf install zenity"
    echo ""
    exit 1
fi

echo "✅ Zenity detected: $(zenity --version)"
echo ""

echo "📝 Making scripts executable..."
chmod +x *.sh
echo "✅ Done!"
echo ""

echo "📁 Creating directories..."
mkdir -p Databases
mkdir -p /tmp/dbms_transactions
echo "✅ Done!"
echo ""

echo "📋 Initializing log system..."
touch Databases/dbms.log
touch Databases/error.log
touch Databases/query.log
touch Databases/.audit.log
touch Databases/.backup.log
echo "✅ Done!"
echo ""

echo "╔════════════════════════════════════════════════════════════╗"
echo "║               DEFAULT LOGIN CREDENTIALS                    ║"
echo "╠════════════════════════════════════════════════════════════╣"
echo "║  Username: Waleed                                          ║"
echo "║  Password: Admin123                                        ║"
echo "║                                                            ║"
echo "║  ⚠️  IMPORTANT: Change password after first login!         ║"
echo "╚════════════════════════════════════════════════════════════╝"
echo ""

echo "╔════════════════════════════════════════════════════════════╗"
echo "║                    🌟 NEW FEATURES 🌟                       ║"
echo "╠════════════════════════════════════════════════════════════╣"
echo "║  ✅ SQL-like WHERE queries (AND, OR, LIKE, IN, BETWEEN)    ║"
echo "║  ✅ Aggregate functions (COUNT, SUM, AVG, MIN, MAX)        ║"
echo "║  ✅ JOIN operations (INNER JOIN, LEFT JOIN)                ║"
echo "║  ✅ ORDER BY and LIMIT                                     ║"
echo "║  ✅ Transaction support (BEGIN, COMMIT, ROLLBACK)          ║"
echo "║  ✅ User authentication & roles                            ║"
echo "║  ✅ Backup/Restore & SQL export                            ║"
echo "║  ✅ Comprehensive logging system                           ║"
echo "╚════════════════════════════════════════════════════════════╝"
echo ""

echo "🚀 Setup Complete! Ready to launch!"
echo ""
echo "To start the DBMS, run:"
echo "  ./dbmenu.sh"
echo ""

read -p "Press Enter to launch now, or Ctrl+C to exit..."

./dbmenu.sh
