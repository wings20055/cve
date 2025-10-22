#!/bin/bash
set -e

echo "Starting MySQL..."

# Create directories if they don't exist
mkdir -p /var/lib/mysql /var/run/mysqld /var/log/mysql
chown mysql:mysql /var/lib/mysql /var/run/mysqld /var/log/mysql

# If data directory is empty, initialize it
if [ ! -d "/var/lib/mysql/mysql" ]; then
    echo "Initializing MySQL database..."
    mysqld --initialize-insecure --user=mysql --datadir=/var/lib/mysql
    
    echo "Starting temporary MySQL..."
    mysqld --user=mysql --datadir=/var/lib/mysql --socket=/tmp/mysql.sock --skip-networking --skip-grant-tables &
    pid=$!
    
    # Wait for temporary MySQL
    sleep 10
    
    # Set up database and users
    mysql --socket=/tmp/mysql.sock << EOF
FLUSH PRIVILEGES;
CREATE DATABASE IF NOT EXISTS \`${MYSQL_DATABASE}\`;
CREATE USER IF NOT EXISTS 'root'@'%' IDENTIFIED BY '${MYSQL_ROOT_PASSWORD}';
GRANT ALL ON *.* TO 'root'@'%' WITH GRANT OPTION;
CREATE USER IF NOT EXISTS '${MYSQL_USER}'@'%' IDENTIFIED BY '${MYSQL_PASSWORD}';
GRANT ALL ON \`${MYSQL_DATABASE}\`.* TO '${MYSQL_USER}'@'%';
FLUSH PRIVILEGES;
EOF
    
    # Stop temporary MySQL
    kill $pid
    wait $pid
    echo "MySQL initialization complete"
fi

echo "Starting MySQL server..."
exec mysqld --user=mysql --console
