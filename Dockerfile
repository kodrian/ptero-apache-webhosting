FROM debian:12-slim

RUN apt-get update && apt-get install -y apache2 php libapache2-mod-php php-mysql php-curl php-xml php-mbstring php-zip \
    && rm -rf /var/lib/apt/lists/*

RUN mkdir -p /home/container/public_html /home/container/logs /home/container/run /home/container/lock /home/container/apache

RUN echo '<?php echo "<h1>Apache + PHP Working</h1>"; echo "PHP Version: " . phpversion(); ?>' > /home/container/public_html/index.php

RUN cat > /home/container/start.sh <<'EOF'
#!/bin/bash
set -e

PORT=${SERVER_PORT:-8080}

cat > /home/container/apache/apache2.conf <<APACHECONF
ServerRoot "/home/container/apache"
PidFile /home/container/run/apache2.pid
Mutex file:/home/container/lock default
ServerName localhost

Listen ${PORT}

LoadModule mpm_prefork_module /usr/lib/apache2/modules/mod_mpm_prefork.so
LoadModule authz_core_module /usr/lib/apache2/modules/mod_authz_core.so
LoadModule dir_module /usr/lib/apache2/modules/mod_dir.so
LoadModule mime_module /usr/lib/apache2/modules/mod_mime.so
LoadModule log_config_module /usr/lib/apache2/modules/mod_log_config.so
LoadModule unixd_module /usr/lib/apache2/modules/mod_unixd.so
LoadModule alias_module /usr/lib/apache2/modules/mod_alias.so
LoadModule php_module /usr/lib/apache2/modules/libphp.so

User container
Group container

ErrorLog /home/container/logs/error.log
CustomLog /home/container/logs/access.log combined

DirectoryIndex index.php index.html

TypesConfig /etc/mime.types
AddType application/x-httpd-php .php

DocumentRoot /home/container/public_html

<Directory /home/container/public_html>
    Options Indexes FollowSymLinks
    AllowOverride All
    Require all granted
</Directory>
APACHECONF

echo "Apache started on port ${PORT}"
exec apache2 -f /home/container/apache/apache2.conf -DFOREGROUND
EOF

RUN chmod +x /home/container/start.sh && useradd -m -d /home/container -s /bin/bash container || true && chown -R container:container /home/container

WORKDIR /home/container

CMD ["bash", "/home/container/start.sh"]