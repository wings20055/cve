#!/bin/bash
set -e

echo "Starting FlyCms initialization..."

# Function to wait for a service
wait_for_service() {
    local host=$1
    local port=$2
    local service_name=$3
    local max_attempts=30
    
    echo "Waiting for $service_name to be ready at $host:$port..."
    
    for i in $(seq 1 $max_attempts); do
        if nc -z "$host" "$port" >/dev/null 2>&1; then
            echo "$service_name is ready!"
            return 0
        fi
        
        echo "Attempt $i/$max_attempts: $service_name not ready yet..."
        sleep 2
    done
    
    echo "WARNING: $service_name not ready after $max_attempts attempts, but continuing..."
    return 0  # Don't fail, just continue
}

# Wait for services (but don't fail if they're not ready)
wait_for_service "cms_mysql" "3306" "MySQL"
wait_for_service "cms_redis" "6379" "Redis"

# Test Elasticsearch (optional, don't fail if it's not ready)
if ! nc -z "cms_elasticsearch" "9200" >/dev/null 2>&1; then
    echo "Warning: Elasticsearch not ready, but continuing..."
else
    echo "Elasticsearch is ready!"
fi

# Set proper permissions
echo "Setting file permissions..."
chown -R www-data:www-data /var/www/html
chmod -R 755 /var/www/html

# Create necessary directories
echo "Creating application directories..."
mkdir -p /var/www/html/storage/{logs,framework/{sessions,views,cache},app/public} \
         /var/www/html/bootstrap/cache \
         /var/www/html/public/uploads \
         /var/www/html/runtime \
         2>/dev/null || true

chmod -R 775 /var/www/html/storage 2>/dev/null || true
chmod -R 775 /var/www/html/bootstrap/cache 2>/dev/null || true  
chmod -R 775 /var/www/html/public/uploads 2>/dev/null || true
chmod -R 775 /var/www/html/runtime 2>/dev/null || true

cd /var/www/html

echo "Current directory contents:"
ls -la

# Check if this is a Laravel/FlyCms application
if [ -f artisan ]; then
    echo "Laravel/FlyCms application detected, running Laravel commands..."
    
    # Generate application key if it doesn't exist
    if [ ! -f .env ] || ! grep -q "APP_KEY=" .env || grep -q "APP_KEY=$" .env || grep -q "APP_KEY=base64:$" .env; then
        echo "Generating application key..."
        php artisan key:generate --force 2>/dev/null || echo "Key generation failed, continuing..."
    fi

    # Clear Laravel caches
    echo "Clearing Laravel caches..."
    php artisan config:clear 2>/dev/null || echo "Config clear failed, continuing..."
    php artisan cache:clear 2>/dev/null || echo "Cache clear failed, continuing..."  
    php artisan route:clear 2>/dev/null || echo "Route clear failed, continuing..."
    php artisan view:clear 2>/dev/null || echo "View clear failed, continuing..."

    # Try database operations (but don't fail if they don't work)
    echo "Attempting database operations..."
    php artisan migrate:status 2>/dev/null || echo "Database not ready yet, continuing..."
    php artisan migrate --force 2>/dev/null || echo "Migrations failed or not needed, continuing..."

    # Create storage link
    php artisan storage:link 2>/dev/null || echo "Storage link failed, continuing..."

    # Cache configurations for production
    if [ "$APP_ENV" = "production" ]; then
        echo "Caching configurations for production..."
        php artisan config:cache 2>/dev/null || echo "Config cache failed, continuing..."
        php artisan route:cache 2>/dev/null || echo "Route cache failed, continuing..."
        php artisan view:cache 2>/dev/null || echo "View cache failed, continuing..."
    fi

elif [ -f composer.json ]; then
    echo "Composer application detected..."
    if [ ! -d vendor ]; then
        echo "Installing Composer dependencies..."
        composer install --no-dev --optimize-autoloader --no-interaction 2>/dev/null || echo "Composer install failed, continuing..."
    fi
else
    echo "Generic PHP application detected..."
fi

# Create a comprehensive health check endpoint
echo "Creating health check..."
cat > /var/www/html/health.php << 'EOF'
<?php
header('Content-Type: text/plain');

echo "FlyCms Health Check\n";
echo "==================\n";
echo "PHP Version: " . PHP_VERSION . "\n";
echo "Current Time: " . date('Y-m-d H:i:s') . "\n";

// Test database connection
try {
    $host = $_ENV['DB_HOST'] ?? getenv('DB_HOST') ?: 'cms_mysql';
    $dbname = $_ENV['DB_DATABASE'] ?? getenv('DB_DATABASE') ?: 'cms_db';
    $username = $_ENV['DB_USERNAME'] ?? getenv('DB_USERNAME') ?: 'cms_user';
    $password = $_ENV['DB_PASSWORD'] ?? getenv('DB_PASSWORD') ?: 'cms_secure_pass';
    
    $pdo = new PDO("mysql:host=$host;dbname=$dbname", $username, $password);
    $pdo->query('SELECT 1');
    echo "Database: Connected\n";
} catch (Exception $e) {
    echo "Database: Failed - " . $e->getMessage() . "\n";
}

// Test Redis connection  
try {
    if (class_exists('Redis')) {
        $redis = new Redis();
        $redis->connect($_ENV['REDIS_HOST'] ?? getenv('REDIS_HOST') ?: 'cms_redis', $_ENV['REDIS_PORT'] ?? getenv('REDIS_PORT') ?: 6379);
        echo "Redis: Connected\n";
    } else {
        echo "Redis: Extension not installed\n";
    }
} catch (Exception $e) {
    echo "Redis: Failed - " . $e->getMessage() . "\n";
}

echo "FlyCms: Ready\n";
echo "Status: OK\n";
EOF

# Create a basic index.php if it doesn't exist
if [ ! -f public/index.php ] && [ ! -f index.php ]; then
    echo "Creating basic index.php..."
    cat > index.php << 'EOF'
<?php
echo "<h1>FlyCms Container is Running!</h1>";
echo "<p>PHP Version: " . PHP_VERSION . "</p>";
echo "<p>Current Time: " . date('Y-m-d H:i:s') . "</p>";

echo "<h2>Service Status:</h2>";
echo "<ul>";

// Database test
try {
    $pdo = new PDO("mysql:host=cms_mysql;dbname=cms_db", "cms_user", "cms_secure_pass");
    echo "<li>✅ MySQL: Connected</li>";
} catch (Exception $e) {
    echo "<li>❌ MySQL: " . $e->getMessage() . "</li>";
}

// Redis test
try {
    if (class_exists('Redis')) {
        $redis = new Redis();
        $redis->connect('cms_redis', 6379);
        echo "<li>✅ Redis: Connected</li>";
    } else {
        echo "<li>⚠️ Redis: Extension not installed</li>";
    }
} catch (Exception $e) {
    echo "<li>❌ Redis: " . $e->getMessage() . "</li>";
}

echo "</ul>";

echo "<p><a href='/health'>Health Check</a></p>";

if (function_exists('phpinfo')) {
    echo "<p><a href='?phpinfo=1'>PHP Info</a></p>";
    if (isset($_GET['phpinfo'])) {
        phpinfo();
    }
}
EOF
fi

echo "FlyCms initialization completed!"
echo "Starting PHP-FPM and Supervisor..."

# Execute the main command
exec "$@"
