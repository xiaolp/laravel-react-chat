#!/bin/sh
set -e

# If the first argument is 'artisan', run it with the PHP CLI
if [ "$1" = 'artisan' ]; then
  shift
  exec php /var/www/html/artisan "$@"
fi

# If a custom command is provided, run it directly
if [ "$#" -gt 0 ]; then
  exec "$@"
fi

# Default: start php-fpm in the foreground
exec php-fpm -F
