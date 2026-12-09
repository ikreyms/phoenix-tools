FROM ubuntu:24.04

ENV TZ=Indian/Maldives
RUN ln -snf /usr/share/zoneinfo/$TZ /etc/localtime && echo $TZ > /etc/timezone

RUN apt-get update && apt-get install -y --no-install-recommends \
    software-properties-common \
    && add-apt-repository ppa:ondrej/php \
    && apt-get update \
    && apt-get install -y --no-install-recommends \
    php8.3-cli \
    php8.3-fpm \
    php8.3-mysql \
    php8.3-mbstring \
    php8.3-xml \
    php8.3-zip \
    php8.3-gd \
    php8.3-redis \
    php8.3-curl \
    php8.3-xdebug \
    php8.3-ldap \
    php8.3-bcmath \
    php8.3-intl \
    php8.3-opcache \
    nginx \
    git \
    curl \
    unzip \
    zip \
    sudo \
    && curl -sS https://getcomposer.org/installer | php -- --install-dir=/usr/local/bin --filename=composer \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

RUN phpenmod pdo_mysql

# Install Node.js 20.x LTS and Yarn
RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates \
    gnupg \
    && mkdir -p /etc/apt/keyrings \
    && curl -fsSL https://deb.nodesource.com/gpgkey/nodesource-repo.gpg.key | gpg --dearmor -o /etc/apt/keyrings/nodesource.gpg \
    && echo "deb [signed-by=/etc/apt/keyrings/nodesource.gpg] https://deb.nodesource.com/node_20.x nodistro main" | tee /etc/apt/sources.list.d/nodesource.list \
    && apt-get update \
    && apt-get install -y --no-install-recommends nodejs \
    && npm install -g yarn \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

RUN userdel -r ubuntu 2>/dev/null || true && \
    useradd -u 1000 -g www-data -m -s /bin/bash user && \
    echo "user:user" | chpasswd && \
    adduser user sudo && \
    echo "user ALL=(ALL) NOPASSWD:ALL" >> /etc/sudoers

# Configure PHP-FPM to run in foreground and fix permissions
RUN sed -i 's/user = www-data/user = user/g' /etc/php/8.3/fpm/pool.d/www.conf && \
    sed -i 's/group = www-data/group = www-data/g' /etc/php/8.3/fpm/pool.d/www.conf && \
    sed -i 's/;daemonize = yes/daemonize = no/g' /etc/php/8.3/fpm/php-fpm.conf && \
    mkdir -p /var/run/php && \
    chown user:www-data /var/run/php

COPY nginx.conf /etc/nginx/sites-available/default

WORKDIR /var/www

RUN chown -R user:www-data /var/www && \
    chmod -R 755 /var/www

# Create start script
RUN echo '#!/bin/bash\n\
php-fpm8.3 &\n\
nginx -g "daemon off;"' > /start.sh && \
    chmod +x /start.sh

EXPOSE 80

CMD ["/start.sh"]