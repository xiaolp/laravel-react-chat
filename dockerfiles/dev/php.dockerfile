FROM php:8.2-fpm-alpine

# Build arguments
ARG UID=1000
ARG GID=1000
ARG INSTALL_XDEBUG=0

ENV UID=${UID}
ENV GID=${GID}
ENV COMPOSER_ALLOW_SUPERUSER=1
ENV COMPOSER_HOME=/composer

# Create application dir
RUN mkdir -p /var/www/html
WORKDIR /var/www/html

# Install system deps and build tools
RUN apk add --no-cache --virtual .build-deps \
    $PHPIZE_DEPS \
    build-base \
    autoconf \
    linux-headers \
    imagemagick-dev \
    libzip-dev \
    zlib-dev \
    libpng-dev \
    freetype-dev \
    libjpeg-turbo-dev \
    icu-dev \
    libxml2-dev \
    oniguruma-dev \
    && apk add --no-cache \
    bash \
    git \
    curl \
    openssh-client \
    nodejs npm \
    && npm install -g pnpm yarn \
    # Clean npm cache
    && npm cache clean --force

# Install PHP extensions
RUN docker-php-ext-configure gd --with-freetype --with-jpeg \
    && docker-php-ext-install -j$(nproc) pdo pdo_mysql mbstring exif pcntl bcmath gd intl zip opcache xml sockets

# PECL extensions
RUN pecl channel-update pecl.php.net \
    && pecl install redis imagick \
    && docker-php-ext-enable redis imagick || true

# Optional: install Xdebug when requested
RUN if [ "$INSTALL_XDEBUG" = "1" ]; then pecl install xdebug && docker-php-ext-enable xdebug; fi

# Composer (copied from official image)
COPY --from=composer:latest /usr/bin/composer /usr/local/bin/composer

# MacOS staff group's gid is 20, so is the dialout group in alpine linux. We're not using it, let's just remove it.
RUN delgroup dialout || true

# Create laravel user with passed UID/GID and set permissions
RUN addgroup -g ${GID} --system laravel \
    && adduser -G laravel --system -D -s /bin/sh -u ${UID} laravel \
    && chown -R laravel:laravel /var/www/html

# Configure PHP-FPM to use the laravel user
RUN sed -i "s/user = www-data/user = laravel/g" /usr/local/etc/php-fpm.d/www.conf \
    && sed -i "s/group = www-data/group = laravel/g" /usr/local/etc/php-fpm.d/www.conf \
    && echo "php_admin_flag[log_errors] = on" >> /usr/local/etc/php-fpm.d/www.conf

# Install runtime libs and reduce image size
RUN apk add --no-cache \
    freetype \
    libpng \
    libjpeg-turbo \
    zlib \
    libzip \
    icu-libs \
    libxml2 \
    imagemagick \
    libgomp \
    && apk del .build-deps \
    && rm -rf /var/cache/apk/* /tmp/* /usr/share/man /var/www/html/.npm /root/.npm

# Expose FPM port
EXPOSE 9000

# Copy entrypoint helper script and make it executable
COPY docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh
RUN chmod +x /usr/local/bin/docker-entrypoint.sh

# Use the helper script as the image entrypoint
ENTRYPOINT ["/usr/local/bin/docker-entrypoint.sh"]

# Switch to non-root user
USER laravel

# Default command (will be run by the entrypoint when no args are passed)
CMD ["php-fpm", "-F"]

# Notes:
# - This Dockerfile is intended for development. It installs Node and npm/pnpm/yarn to build frontend assets.
# - For production images, remove dev tools/build deps and install only required extensions.
# - To enable Xdebug: build with --build-arg INSTALL_XDEBUG=1
# - You can now run artisan via:
#     docker-compose run --rm php artisan migrate --seed
#   The entrypoint will forward the `artisan ...` invocation to `php /var/www/html/artisan ...`
