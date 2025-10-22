#!/bin/bash
set -eo pipefail

# Redis Docker entrypoint script for Ubuntu

# Check if we're running as root and need to switch to redis user
if [ "$(id -u)" = '0' ]; then
    # Ensure proper ownership of data directory
    chown -R redis:redis /data /var/log/redis
    
    # Execute command as redis user
    exec gosu redis "$0" "$@"
fi

# If running Redis server
if [ "$1" = 'redis-server' ]; then
    # Create necessary directories if they don't exist
    mkdir -p /data /var/log/redis
    
    # Default to our config if no config specified
    if [ "$#" -eq 1 ]; then
        set -- redis-server /etc/redis/redis.conf
    fi
fi

# Execute the command
exec "$@"
