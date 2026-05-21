# Docker run
* docker run -d  --name zookeeper  -p 2181:2181  -e ZOO_CLIENT_PORT=2181  -e ZOO_TICK_TIME=2000 zookeeper:3.9.4
* docker run -d --name zoonavigator -p 9000:9000 -e HTTP_PORT=9000 --restart unless-stopped elkozmon/zoonavigator

* docker run --name mysql -p 3306:3306 -v mysql_volume:/var/lib/mysql/ -d -e "MYSQL_ROOT_PASSWORD=admin" mysql:8.4.9

* docker run --name mariadb -p 3307:3306 -v mariadb_volume:/var/lib/mysql/ -d -e "MARIADB_ROOT_PASSWORD=admin" mariadb

* docker run --name postgresql -e POSTGRES_USER=postgres -e POSTGRES_PASSWORD=admin -p 5432:5432 -v postgresql_volume:/var/lib/postgresql/data -d postgres

* docker run -p 8080:8080 -e KEYCLOAK_ADMIN=admin -e KEYCLOAK_ADMIN_PASSWORD=admin quay.io/keycloak/keycloak:20.0.1 start-dev

* docker run --name redis -d -p 6379:6379 -e REDIS_PASSWORD=admin bitnami/redis:latest

* docker run -d --name rabbitmq -e RABBITMQ_DEFAULT_USER=root -e RABBITMQ_DEFAULT_PASS=admin -p 5672:5672 -p 15672:15672 -v rabbitmq_data:/var/lib/rabbitmq rabbitmq:management

* docker run --name mongodb -p 27017:27017 -v mongodb_volume:/data/db -d -e MONGO_INITDB_ROOT_USERNAME=root -e MONGO_INITDB_ROOT_PASSWORD=admin mongo
