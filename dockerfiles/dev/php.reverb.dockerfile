# Start from a base PHP image with the required extensions
FROM php:8.2-apache

# Set the working directory inside the container
WORKDIR /var/www/html

# Install necessary PHP extensions, including pcntl for process control
RUN docker-php-ext-configure pcntl --enable-pcntl \
    && docker-php-ext-install pcntl \
    && docker-php-ext-enable pcntl

# Expose the port Reverb will run on (default is 8080)
EXPOSE 8080

# Command to run the Reverb server when the container starts
# CMD [ "php", "artisan", "reverb:start", "--host=0.0.0.0" ]
CMD [ "php", "artisan", "reverb:start" ]
