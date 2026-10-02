# Truy cập web bị chặn qua VPS

## So sánh các phương pháp

| Phương pháp | Độ khó | Ổn định | Chống DPI | Phạm vi |
|---|---|---|---|---|
| **SSH SOCKS** | Dễ | Trung bình | Yếu | Browser |
| **WireGuard VPN** | Trung bình | Cao | Trung bình | Cả máy |
| **Shadowsocks** | Trung bình | Cao | Tốt | Browser/Cả máy |
| **V2Ray/Xray** | Khó | Cao | Rất tốt | Cả máy |

> **Khuyến nghị:** Bắt đầu với SSH SOCKS. Chỉ leo lên cách khác nếu SSH bị chặn.

---

# Cách 1 — SSH SOCKS Proxy

## Mô hình

```
Máy LG (Windows) ──SSH tunnel──► VPS (Ubuntu 22) ──► claude.ai / AI sites
Máy LG (Windows) ──────────────────────────────────► gitlab.lg.com (nội bộ, đi thẳng)
```

---

## Yêu cầu

| | Máy LG | VPS |
|---|---|---|
| OS | Windows 10/11 | Ubuntu 22 |
| Cần cài | Không (OpenSSH có sẵn) | Không (openssh-server có sẵn) |
| Port cần mở | - | 22 (SSH) |

---

## Bước 1: Tạo SSH SOCKS tunnel

Mở PowerShell trên máy LG, chạy:

```powershell
ssh -D 1080 -N -C root@<VPS_IP>
```

- `-D 1080` → mở SOCKS5 proxy ở port 1080 trên máy LG
- `-N` → không mở shell, chỉ forward
- `-C` → bật nén

> Giữ cửa sổ PowerShell này mở. Đóng = mất proxy.

---

## Bước 2: Tạo PAC file (proxy tự động theo domain)

Tạo file `C:\proxy.pac` với nội dung:

```javascript
function FindProxyForURL(url, host) {
    var proxyList = [
        "claude.ai",
        "anthropic.com",
        "openai.com",
        "chatgpt.com",
        "gemini.google.com",
        "grok.com",
        "perplexity.ai",
        "copilot.microsoft.com"
    ];

    for (var i = 0; i < proxyList.length; i++) {
        if (dnsDomainIs(host, proxyList[i]) ||
            shExpMatch(host, "*." + proxyList[i])) {
            return "SOCKS5 127.0.0.1:1080";
        }
    }

    // Mặc định đi thẳng, không qua proxy
    return "DIRECT";
}
```

> Muốn thêm site mới bị chặn → thêm domain vào `proxyList` rồi reload browser.

---

## Bước 3: Cấu hình Firefox dùng PAC file

1. Mở Firefox → **Settings** → tìm **"proxy"** → click **Settings...**
2. Chọn **Automatic proxy configuration URL**
3. Điền: `file:///C:/proxy.pac`
4. Click **OK** → **Reload** Firefox

---

## Bước 4: Kiểm tra

| Kiểm tra | Kết quả mong đợi |
|---|---|
| Vào `whatismyip.com` | Hiện IP của VPS |
| Vào `claude.ai` | Load bình thường |
| Vào `gitlab.lg.com` | Vẫn đi thẳng, không qua VPS |

---

## Tự động khởi động tunnel cùng Windows

Để không cần mở tay mỗi lần bật máy, tạo Task Scheduler:

**Bước 1:** Tạo file `C:\ssh-tunnel.bat`:
```bat
ssh -D 1080 -N -C -o StrictHostKeyChecking=no -o ServerAliveInterval=60 root@<VPS_IP>
```

**Bước 2:** Mở **Task Scheduler** → Create Task:
- **General** → tick "Run whether user is logged on or not"
- **Triggers** → New → At startup
- **Actions** → New → Start program → `C:\ssh-tunnel.bat`
- **Settings** → tick "Restart if the task fails", every 1 minute

---

## Xử lý lỗi thường gặp

| Lỗi | Nguyên nhân | Cách fix |
|---|---|---|
| `Connection refused` | VPS chưa khởi động SSH | `sudo systemctl start ssh` trên VPS |
| `Connection timed out` | Sai IP hoặc port 22 bị chặn | Kiểm tra lại IP VPS, thử port 443 |
| Vào claude.ai vẫn không được | Tunnel chưa chạy | Kiểm tra cửa sổ PowerShell còn mở không |
| Vào site nội bộ bị lỗi | Domain chưa có trong PAC | Kiểm tra lại PAC file, domain đúng chưa |

---

## Mở rộng: Dùng port 443 nếu port 22 bị chặn

Trên VPS, thêm SSH listen thêm port 443:

```bash
sudo nano /etc/ssh/sshd_config
# Thêm dòng:
Port 443

sudo systemctl restart ssh
```

Trên máy LG đổi lệnh thành:
```powershell
ssh -p 443 -D 1080 -N -C root@<VPS_IP>
```

---

# Cách 2 — WireGuard VPN

## Mô hình

```
Máy LG (Windows) ──WireGuard (UDP 51820)──► VPS (Ubuntu 22) ──► Internet
```

Khác SSH SOCKS: **cả máy** đi qua VPS, không chỉ browser. Mọi app đều hưởng lợi.

---

## Phía VPS — Cài và cấu hình server

### 1. Cài WireGuard

```bash
sudo apt update && sudo apt install -y wireguard
```

### 2. Tạo key cho server

```bash
cd /etc/wireguard
wg genkey | tee server_private.key | wg pubkey > server_public.key
chmod 600 server_private.key
cat server_private.key   # lưu lại
cat server_public.key    # lưu lại, cần điền vào config client
```

### 3. Tạo key cho client (máy LG)

```bash
wg genkey | tee client_private.key | wg pubkey > client_public.key
cat client_private.key   # lưu lại, cần điền vào config client
cat client_public.key    # lưu lại, cần điền vào config server
```

### 4. Tạo file cấu hình server

```bash
sudo nano /etc/wireguard/wg0.conf
```

```ini
[Interface]
Address = 10.0.0.1/24
ListenPort = 51820
PrivateKey = <server_private.key>

PostUp = iptables -A FORWARD -i wg0 -j ACCEPT; iptables -t nat -A POSTROUTING -o eth0 -j MASQUERADE
PostDown = iptables -D FORWARD -i wg0 -j ACCEPT; iptables -t nat -D POSTROUTING -o eth0 -j MASQUERADE

[Peer]
PublicKey = <client_public.key>
AllowedIPs = 10.0.0.2/32
```

> Kiểm tra đúng interface mạng: `ip route | grep default` — thay `eth0` nếu cần.

### 5. Bật IP forwarding

```bash
echo "net.ipv4.ip_forward=1" | sudo tee -a /etc/sysctl.conf
sudo sysctl -p
```

### 6. Khởi động WireGuard

```bash
sudo systemctl enable wg-quick@wg0
sudo systemctl start wg-quick@wg0
sudo ufw allow 51820/udp && sudo ufw reload
```

---

## Phía máy LG — Cài và cấu hình client

### 1. Tải WireGuard for Windows

Tải và cài tại: https://www.wireguard.com/install/

### 2. Tạo file cấu hình client

Tạo file `C:\wireguard\lg-client.conf`:

```ini
[Interface]
PrivateKey = <client_private.key>
Address = 10.0.0.2/24
DNS = 1.1.1.1

[Peer]
PublicKey = <server_public.key>
Endpoint = <VPS_IP>:51820
AllowedIPs = 0.0.0.0/0
PersistentKeepalive = 25
```

> **Split tunneling** (chỉ route site bị chặn, còn lại đi thẳng):
> Thay `AllowedIPs = 0.0.0.0/0` bằng IP cụ thể của các site cần proxy.

### 3. Import và kết nối

Mở WireGuard → **Import tunnel(s) from file** → chọn `lg-client.conf` → **Activate**

---

## Kiểm tra

Vào `whatismyip.com` — phải hiện IP VPS.

---

## Xử lý lỗi

| Lỗi | Nguyên nhân | Cách fix |
|---|---|---|
| Không kết nối được | Port 51820 UDP bị chặn | Đổi `ListenPort` sang 443 UDP |
| Kết nối được nhưng không ra internet | Chưa bật IP forwarding | Chạy lại `sysctl -p` trên VPS |
| DNS leak | DNS chưa cấu hình | Thêm `DNS = 1.1.1.1` vào `[Interface]` |

---

# Cách 3 — Shadowsocks

## Mô hình

```
Máy LG (Windows) ──Shadowsocks (TCP/UDP)──► VPS (Ubuntu 22) ──► Internet
```

Traffic ngụy trang, khó bị DPI phát hiện hơn SSH. Phù hợp khi firewall chặn SSH.

---

## Phía VPS — Cài và cấu hình server

### 1. Cài shadowsocks-libev

```bash
sudo apt update && sudo apt install -y shadowsocks-libev
```

### 2. Tạo file cấu hình

```bash
sudo nano /etc/shadowsocks-libev/config.json
```

```json
{
    "server": "0.0.0.0",
    "server_port": 8388,
    "password": "mat_khau_manh_o_day",
    "timeout": 300,
    "method": "chacha20-ietf-poly1305",
    "fast_open": false
}
```

### 3. Khởi động server

```bash
sudo systemctl enable shadowsocks-libev
sudo systemctl start shadowsocks-libev
sudo ufw allow 8388/tcp && sudo ufw allow 8388/udp
sudo ufw reload
```

---

## Phía máy LG — Cài client

### 1. Tải Shadowsocks Windows client

Tải **shadowsocks-windows** tại: https://github.com/shadowsocks/shadowsocks-windows/releases
Giải nén, chạy `Shadowsocks.exe`.

### 2. Cấu hình

Click icon Shadowsocks dưới taskbar → **Servers** → **Edit Servers**:

| Trường | Giá trị |
|---|---|
| Server IP | `<VPS_IP>` |
| Server Port | `8388` |
| Password | `mat_khau_manh_o_day` |
| Encryption | `chacha20-ietf-poly1305` |

### 3. Chọn chế độ proxy

- **PAC Mode** — chỉ site trong danh sách GFWList đi qua proxy (khuyên dùng)
- **Global Mode** — toàn bộ traffic qua proxy

Click **System Proxy** → chọn **PAC Mode** hoặc **Global Mode**.

---

## Kiểm tra

Vào `whatismyip.com` — phải hiện IP VPS.

---

## Xử lý lỗi

| Lỗi | Nguyên nhân | Cách fix |
|---|---|---|
| Không kết nối | Port 8388 bị chặn | Đổi `server_port` sang `443` |
| Chậm | Method mã hóa nặng | Dùng `chacha20-ietf-poly1305` (đã tối ưu) |
| PAC không update | GFWList cũ | Click **Update PAC from GFWList** |

---

# Cách 4 — V2Ray / Xray

## Mô hình

```
Máy LG (Windows) ──VLESS+TLS (port 443)──► VPS (Ubuntu 22) ──► Internet
```

Traffic trông hệt như HTTPS bình thường — khó phát hiện nhất. Dùng khi cả SSH lẫn Shadowsocks đều bị chặn.

---

## Phía VPS — Cài và cấu hình Xray

### 1. Cài Xray

```bash
bash -c "$(curl -L https://github.com/XTLS/Xray-install/raw/main/install-release.sh)" @ install
```

### 2. Tạo UUID

```bash
xray uuid
# copy UUID này để dùng bên dưới
```

### 3. Tạo file cấu hình server

```bash
sudo nano /usr/local/etc/xray/config.json
```

```json
{
  "inbounds": [{
    "port": 443,
    "protocol": "vless",
    "settings": {
      "clients": [{
        "id": "<UUID_vừa_tạo>",
        "flow": "xtls-rprx-vision"
      }],
      "decryption": "none"
    },
    "streamSettings": {
      "network": "tcp",
      "security": "tls",
      "tlsSettings": {
        "certificates": [{
          "certificateFile": "/etc/ssl/xray/cert.crt",
          "keyFile": "/etc/ssl/xray/key.key"
        }]
      }
    }
  }],
  "outbounds": [{
    "protocol": "freedom"
  }]
}
```

### 4. Tạo self-signed certificate

```bash
sudo mkdir -p /etc/ssl/xray
sudo openssl req -x509 -newkey rsa:4096 -keyout /etc/ssl/xray/key.key \
  -out /etc/ssl/xray/cert.crt -days 3650 -nodes -subj "/CN=<VPS_IP>"
```

### 5. Khởi động Xray

```bash
sudo systemctl enable xray
sudo systemctl start xray
sudo ufw allow 443/tcp && sudo ufw reload
```

---

## Phía máy LG — Cài v2rayN client

### 1. Tải v2rayN

Tải tại: https://github.com/2dust/v2rayN/releases
Giải nén, chạy `v2rayN.exe`.

### 2. Thêm server

Click **+** → **Add VLESS server**:

| Trường | Giá trị |
|---|---|
| Address | `<VPS_IP>` |
| Port | `443` |
| UUID | `<UUID_đã_tạo>` |
| Flow | `xtls-rprx-vision` |
| Security | `tls` |
| Allow Insecure | `true` (vì dùng self-signed cert) |

### 3. Kết nối

Click chuột phải icon v2rayN dưới taskbar → **System Proxy** → **Set system proxy**

---

## Kiểm tra

Vào `whatismyip.com` — phải hiện IP VPS.

---

## Xử lý lỗi

| Lỗi | Nguyên nhân | Cách fix |
|---|---|---|
| TLS handshake failed | Certificate sai | Kiểm tra đường dẫn cert trong config |
| Connection refused | Xray chưa chạy | `sudo systemctl status xray` |
| UUID không khớp | Copy thiếu ký tự | Kiểm tra lại UUID server vs client |