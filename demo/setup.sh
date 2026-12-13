#!/bin/sh
set -eu
php -r 'echo "PHP ", PHP_VERSION, ", mongodb extension ", phpversion("mongodb"), "\n";'
mongod --version | head -1
sha256sum tests/QueryTest.php src/Eloquent/Builder.php src/Query/Builder.php vendor/laravel/framework/src/Illuminate/Database/Eloquent/Builder.php
mkdir /tmp/query-db
mongod --dbpath /tmp/query-db --bind_ip 127.0.0.1 --logpath /tmp/query-db.log --fork
