# Run docker-compose

```bash
docker-compose -f .\docker-compose.yml up -d
```

---

## 🔗 Service Ports

| Service | URL |
|---|---|
| **Grafana** | http://localhost:13000 |
| **Prometheus** | http://localhost:19090 |
| **MySQL** | localhost:13306 |
| **PostgreSQL** | localhost:15432 |
| **Redis** | localhost:16379 |
| **Zookeeper** | localhost:12181 |
| **Node Exporter** | http://localhost:19100/metrics |
| **MySQL Exporter** | http://localhost:19104/metrics |
| **Redis Exporter** | http://localhost:19121/metrics |
| **Postgres Exporter** | http://localhost:19187/metrics |
| **Zookeeper Exporter** | http://localhost:18080/metrics |

---

## 📊 Grafana

### Truy cập
```
URL:      http://localhost:13000
Username: admin
Password: admin
```

### Thêm Prometheus Data Source
1. Vào **Connections** → **Data Sources** → **Add data source**
2. Chọn **Prometheus**
3. URL: `http://prometheus:9090`
4. Click **Save & Test**

### Import Dashboard có sẵn
1. Vào **Dashboards** → **Import**
2. Nhập Dashboard ID từ [Grafana Dashboard Hub](https://grafana.com/grafana/dashboards/)

| Dashboard | ID |
|---|---|
| Node Exporter Full | `1860` |
| MySQL Overview | `7362` |
| Redis Dashboard | `763` |
| PostgreSQL Database | `9628` |
| Zookeeper | `10465` |
| Spring Boot | `12685` |
