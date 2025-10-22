<?php
/**
 * FlyCms Database Configuration
 * This file configures FlyCms to use our Docker MySQL setup
 */

return [
    // Default database connection
    'default' => 'mysql',

    // Database connections
    'connections' => [
        'mysql' => [
            'driver' => 'mysql',
            'host' => env('DB_HOST', 'cms_mysql'),
            'port' => env('DB_PORT', '3306'),
            'database' => env('DB_DATABASE', 'cms_db'),
            'username' => env('DB_USERNAME', 'cms_user'),
            'password' => env('DB_PASSWORD', 'cms_secure_pass'),
            'charset' => 'utf8mb4',
            'collation' => 'utf8mb4_unicode_ci',
            'prefix' => env('DB_PREFIX', 'fly_'),
            'timezone' => env('DB_TIMEZONE', '+00:00'),
            'strict' => true,
            'engine' => null,
            'options' => [
                PDO::ATTR_CASE => PDO::CASE_NATURAL,
                PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
                PDO::ATTR_ORACLE_NULLS => PDO::NULL_NATURAL,
                PDO::ATTR_STRINGIFY_FETCHES => false,
                PDO::ATTR_EMULATE_PREPARES => false,
            ],
        ],
    ],

    // Redis configuration for caching
    'redis' => [
        'default' => [
            'host' => env('REDIS_HOST', 'cms_redis'),
            'password' => env('REDIS_PASSWORD', null),
            'port' => env('REDIS_PORT', 6379),
            'database' => 0,
        ],
        'cache' => [
            'host' => env('REDIS_HOST', 'cms_redis'),
            'password' => env('REDIS_PASSWORD', null),
            'port' => env('REDIS_PORT', 6379),
            'database' => 1,
        ],
        'session' => [
            'host' => env('REDIS_HOST', 'cms_redis'),
            'password' => env('REDIS_PASSWORD', null),
            'port' => env('REDIS_PORT', 6379),
            'database' => 2,
        ],
    ],

    // Migration settings
    'migrations' => 'migrations',
];
