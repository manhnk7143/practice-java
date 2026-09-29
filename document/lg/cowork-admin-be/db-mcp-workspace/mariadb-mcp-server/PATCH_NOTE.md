# mariadb-mcp-server 0.0.1 — local patched copy

Nguồn: `npm pack mariadb-mcp-server@0.0.1` (github.com/rjsalgado/mariadb-mcp-server).

## Vì sao patch — 2 bug trong `dist/connection.js`

**Bug 1 (chính): cache connection sai cách.** `executeQuery()` giữ `connection` ở
module scope: lần đầu `pool.getConnection()`, `finally` gọi `release()` trả về pool
nhưng **không set `connection = null`** → mọi lần sau đi nhánh "Reusing existing
connection", dùng thẳng object đã release, **bypass pool hoàn toàn**. Khi socket đó
bị ngắt (NAT/firewall idle — server `wait_timeout` = 28800s nên không phải do
MariaDB) → mọi query sau lỗi `Cannot execute new commands: connection closed`,
phải reconnect MCP bằng tay. Bản gốc còn `release()` 2 lần (catch + finally).

**Bug 2 (phụ):** pool dùng `idleTimeout` mặc định 1800s → giữ connection rảnh
quá lâu, dễ bị NAT ngắt giữa chừng.

## Đã sửa gì — `dist/connection.js`

### `executeQuery()`
- Luôn `pool.getConnection()` cho mỗi query, `finally` release đúng 1 lần rồi
  `connection = null`. Pool tự validate (ping) và cấp connection sống.

### `createConnectionPool()`
```js
idleTimeout: parseInt(process.env.MARIADB_IDLE_TIMEOUT_S || "30", 10), // giây, phải < wait_timeout server
minimumIdle: 0,
minDelayValidation: 0,
pingTimeout: 2000,
```
- `idleTimeout`: pool tự đóng connection rảnh sau N giây → không bao giờ giữ connection đã bị server kill.
- `minimumIdle: 0`: không giữ sẵn connection nào.
- `minDelayValidation: 0` + `pingTimeout`: ping kiểm tra trước khi giao connection cho query.

## Env mới
- `MARIADB_IDLE_TIMEOUT_S` (mặc định 30). Nếu server `wait_timeout` < 30 thì hạ xuống.
  Xem giá trị server: `SHOW VARIABLES LIKE 'wait_timeout';`

## Cài lại (nếu xoá node_modules)
```
cd db-mcp-workspace/mariadb-mcp-server
npm install --omit=dev     # lỗi "tsc not recognized" từ script prepare là vô hại, dist/ đã có sẵn
```
