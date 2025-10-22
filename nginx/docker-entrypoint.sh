#!/bin/bash
set -eo pipefail

# Nginx Docker entrypoint script for Ubuntu

# Function to test nginx configuration
test_nginx_config() {
    nginx -t
}

# If running nginx
if [ "$1" = 'nginx' ]; then
    # Ensure proper permissions
    chown -R www-data:www-data /var/www/html /var/log/nginx
    chmod -R 755 /var/www/html
    chmod -R 775 /var/www/html/uploads /var/www/html/cache /var/www/html/media 2>/dev/null || true
    
    # Create nginx PID directory
    mkdir -p /var/run/nginx
    chown www-data:www-data /var/run/nginx
    
    # Test nginx configuration
    echo "Testing Nginx configuration..."
    if ! test_nginx_config; then
        echo "Nginx configuration test failed!"
        exit 1
    fi
    
    echo "Nginx configuration test passed."
    
    # Create default index.html if it doesn't exist
    if [ ! -f /var/www/html/index.html ]; then
        cat > /var/www/html/index.html <<EOF
<!DOCTYPE html>
<html>
<head>
    <title>CMS Ready</title>
    <style>
        body { font-family: Arial, sans-serif; margin: 40px; text-align: center; }
        .container { max-width: 600px; margin: 0 auto; }
        h1 { color: #333; }
        .status { color: #28a745; font-weight: bold; }
    </style>
</head>
<body>
    <div class="container">
        <h1>CMS Infrastructure Ready</h1>
        <p class="status">✓ Nginx is running</p>
        <p>Your CMS infrastructure is ready to deploy your application.</p>
        <ul style="text-align: left;">
            <li>Database: MySQL 8.0 on port 3306</li>
            <li>Search: Elasticsearch on port 9200</li>
            <li>Cache: Redis on port 6379</li>
            <li>Web Server: Nginx on ports 80/443</li>
        </ul>
    </div>
</body>
</html>
EOF
        chown www-data:www-data /var/www/html/index.html
    fi
fi

# Execute the command
exec "$@"
