FROM ubuntu:22.04

# Prevent interactive prompts during package installation
ENV DEBIAN_FRONTEND=noninteractive

# Install basic packages first
RUN apt-get update && \
    apt-get install -y \
        software-properties-common \
        ca-certificates \
        lsb-release \
        apt-transport-https \
        curl \
        wget \
        unzip \
        git \
        netcat-openbsd \
        mysql-client \
    && add-apt-repository ppa:ondrej/php \
    && apt-get update && \
    apt-get clean \
    && rm -rf /var/lib/apt/lists/*

# Install PHP 8.1 and required extensions for FlyCms (only real packages)
RUN apt-get update && \
    apt-get install -y \
        php8.1-fpm \
        php8.1-cli \
        php8.1-common \
        php8.1-mysql \
        php8.1-zip \
        php8.1-gd \
        php8.1-mbstring \
        php8.1-curl \
        php8.1-xml \
        php8.1-bcmath \
        php8.1-intl \
        php8.1-redis \
        php8.1-dev \
        php8.1-imap \
        php8.1-opcache \
        php8.1-soap \
        php8.1-xsl \
        supervisor \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

# Try to install optional extensions that may or may not be available
RUN apt-get update && \
    (apt-get install -y php8.1-imagick || echo "ImageMagick extension not available, skipping...") && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/*

# Install Composer
RUN curl -sS https://getcomposer.org/installer | php -- --install-dir=/usr/local/bin --filename=composer

# Create directories
RUN mkdir -p /var/www/html \
             /var/log/php8.1-fpm \
             /run/php \
             /var/log/supervisor

# Configure PHP-FPM to listen on port 9000
RUN sed -i 's/listen = \/run\/php\/php8.1-fpm.sock/listen = 9000/g' /etc/php/8.1/fpm/pool.d/www.conf && \
    sed -i 's/;listen.allowed_clients = 127.0.0.1/listen.allowed_clients = 127.0.0.1,172.30.0.0\/16/g' /etc/php/8.1/fpm/pool.d/www.conf

# PHP Configuration for FlyCms
RUN echo "; FlyCms PHP Configuration" > /etc/php/8.1/fpm/conf.d/99-flycms.ini && \
    echo "memory_limit = 512M" >> /etc/php/8.1/fpm/conf.d/99-flycms.ini && \
    echo "upload_max_filesize = 100M" >> /etc/php/8.1/fpm/conf.d/99-flycms.ini && \
    echo "post_max_size = 100M" >> /etc/php/8.1/fpm/conf.d/99-flycms.ini && \
    echo "max_execution_time = 300" >> /etc/php/8.1/fpm/conf.d/99-flycms.ini && \
    echo "max_input_vars = 3000" >> /etc/php/8.1/fpm/conf.d/99-flycms.ini && \
    echo "date.timezone = UTC" >> /etc/php/8.1/fpm/conf.d/99-flycms.ini && \
    echo "opcache.enable = 1" >> /etc/php/8.1/fpm/conf.d/99-flycms.ini && \
    echo "opcache.memory_consumption = 128" >> /etc/php/8.1/fpm/conf.d/99-flycms.ini && \
    echo "opcache.max_accelerated_files = 10000" >> /etc/php/8.1/fpm/conf.d/99-flycms.ini && \
    echo "opcache.revalidate_freq = 2" >> /etc/php/8.1/fpm/conf.d/99-flycms.ini && \
    echo "opcache.validate_timestamps = 1" >> /etc/php/8.1/fpm/conf.d/99-flycms.ini

# Copy the same config for CLI
RUN cp /etc/php/8.1/fpm/conf.d/99-flycms.ini /etc/php/8.1/cli/conf.d/99-flycms.ini

# Set working directory
WORKDIR /var/www/html

# Clone FlyCms from Gitee (try multiple repositories)
RUN echo "Attempting to clone FlyCms..." && \
    (git clone https://gitee.com/flycms_1/flycms-admin.git . && echo "Successfully cloned flycms-admin") || \
    (git clone https://gitee.com/rust-shop/FlyCms.git . && echo "Successfully cloned FlyCms") || \
    (echo "Failed to clone FlyCms repositories, creating basic PHP structure..." && \
     mkdir -p public config storage/app/public storage/framework/{sessions,views,cache} bootstrap/cache && \
     echo "<?php" > public/index.php && \
     echo "echo '<h1>FlyCms Container Ready</h1>';" >> public/index.php && \
     echo "echo '<p>Please clone FlyCms manually or check the repositories.</p>';" >> public/index.php && \
     echo "phpinfo();" >> public/index.php && \
     echo "?>" >> public/index.php)

# Remove .git directory if it exists
RUN rm -rf .git

# Create necessary directories for FlyCms
RUN mkdir -p storage/app/public \
             storage/framework/sessions \
             storage/framework/views \
             storage/framework/cache \
             storage/logs \
             bootstrap/cache \
             public/uploads \
             runtime \
             temp

# Copy configuration files
COPY flycms-config.php /tmp/flycms-config.php
COPY flycms-env.php /tmp/flycms-env.php

# Setup configurations
RUN if [ -d config ]; then \
        cp /tmp/flycms-config.php config/database.php 2>/dev/null || echo "Laravel config setup"; \
    fi && \
    cp /tmp/flycms-env.php .env && \
    rm /tmp/flycms-config.php /tmp/flycms-env.php

# Install Composer dependencies if composer.json exists
RUN if [ -f composer.json ]; then \
        echo "Installing Composer dependencies..." && \
        composer install --no-dev --optimize-autoloader --no-interaction || \
        echo "Composer install failed, continuing..."; \
    else \
        echo "No composer.json found, creating basic composer.json for PHP project" && \
        echo '{"require":{"php":">=7.4"},"autoload":{"psr-4":{"App\\\\":"app/"}}}' > composer.json; \
    fi

# Set proper permissions
RUN chown -R www-data:www-data /var/www/html && \
    chmod -R 755 /var/www/html && \
    chmod -R 775 /var/www/html/storage 2>/dev/null || echo "No storage directory" && \
    chmod -R 775 /var/www/html/bootstrap/cache 2>/dev/null || echo "No bootstrap/cache directory" && \
    chmod -R 775 /var/www/html/public/uploads 2>/dev/null || echo "No uploads directory" && \
    chmod -R 775 /var/www/html/runtime 2>/dev/null || echo "No runtime directory" && \
    chmod -R 775 /var/www/html/temp 2>/dev/null || echo "No temp directory"

# Create supervisor configuration
COPY supervisord.conf /etc/supervisor/conf.d/supervisord.conf

# Copy entrypoint script
COPY docker-entrypoint.sh /usr/local/bin/flycms-entrypoint.sh
RUN chmod +x /usr/local/bin/flycms-entrypoint.sh

# Create basic health check
RUN echo "<?php echo 'FlyCms PHP-FPM is running!'; ?>" > /var/www/html/health.php

# Expose PHP-FPM port
EXPOSE 9000

ENTRYPOINT ["flycms-entrypoint.sh"]
CMD ["/usr/bin/supervisord", "-c", "/etc/supervisor/conf.d/supervisord.conf"] configurations
RUN if [ -d config ]; then \
        cp /tmp/flycms-config.php config/database.php 2>/dev/null || echo "Laravel config setup"; \
    fi && \
    cp /tmp/flycms-env.php .env && \
    rm /tmp/flycms-config.php /tmp/flycms-env.php

# Install Composer dependencies if composer.json exists
RUN if [ -f composer.json ]; then \
        echo "Installing Composer dependencies..." && \
        composer install --no-dev --optimize-autoloader --no-interaction || \
        echo "Composer install failed, continuing..."; \
    else \
        echo "No composer.json found, creating basic composer.json for PHP project" && \
        echo '{"require":{"php":">=7.4"},"autoload":{"psr-4":{"App\\\\":"app/"}}}' > composer.json; \
    fi

# Set proper permissions
RUN chown -R www-data:www-data /var/www/html && \
    chmod -R 755 /var/www/html && \
    chmod -R 775 /var/www/html/storage 2>/dev/null || echo "No storage directory" && \
    chmod -R 775 /var/www/html/bootstrap/cache 2>/dev/null || echo "No bootstrap/cache directory" && \
    chmod -R 775 /var/www/html/public/uploads 2>/dev/null || echo "No uploads directory" && \
    chmod -R 775 /var/www/html/runtime 2>/dev/null || echo "No runtime directory" && \
    chmod -R 775 /var/www/html/temp 2>/dev/null || echo "No temp directory"

# Create supervisor configuration
COPY supervisord.conf /etc/supervisor/conf.d/supervisord.conf

# Copy entrypoint script
COPY docker-entrypoint.sh /usr/local/bin/flycms-entrypoint.sh
RUN chmod +x /usr/local/bin/flycms-entrypoint.sh

# Create basic health check
RUN echo "<?php echo 'FlyCms PHP-FPM is running!'; ?>" > /var/www/html/health.php

# Expose PHP-FPM port
EXPOSE 9000

ENTRYPOINT ["flycms-entrypoint.sh"]
CMD ["/usr/bin/supervisord", "-c", "/etc/supervisor/conf.d/supervisord.conf"]
