# Run zookeeper server
* docker run -d  --name zookeeper  -p 2181:2181  -e ZOO_CLIENT_PORT=2181  -e ZOO_TICK_TIME=2000 zookeeper:3.9.4
* docker run -d -p 9000:9000 -e HTTP_PORT=9000 --name zoonavigator --restart unless-stopped elkozmon/zoonavigator