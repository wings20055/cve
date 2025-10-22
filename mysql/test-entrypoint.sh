#!/bin/bash

# Simple MySQL test - create this as mysql/test-entrypoint.sh

echo "=== Simple MySQL Test ==="
echo "User: $(id)"
echo "MySQL version:"
mysqld --version

echo "Testing MySQL initialization:"
mkdir -p /tmp/mysql-test
chown mysql:mysql /tmp/mysql-test

echo "Attempting to initialize MySQL..."
gosu mysql mysqld --initialize-insecure --datadir=/tmp/mysql-test

echo "Initialization result: $?"
ls -la /tmp/mysql-test

echo "Attempting to start MySQL in safe mode..."
gosu mysql mysqld --datadir=/tmp/mysql-test --socket=/tmp/test.sock --skip-networking --skip-grant-tables &
pid=$!

sleep 5
echo "MySQL PID: $pid"

if kill -0 $pid 2>/dev/null; then
    echo "MySQL is running!"
    mysql --socket=/tmp/test.sock -e "SELECT 'MySQL is working!' as test;"
    kill $pid
    wait $pid
else
    echo "MySQL failed to start"
fi

echo "Test complete"
