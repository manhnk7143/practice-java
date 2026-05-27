#!/bin/bash
# setup-proxy-server.sh
# Chay tren VPS Ubuntu de setup SSH tunnel proxy
# Usage: sudo bash setup-proxy-server.sh

set -e

echo "================================================"
echo " VPS SSH Tunnel Proxy Setup"
echo "================================================"

# --- 0. Fix hostname ---
echo "[0/3] Fix hostname..."
grep -qF "$(hostname)" /etc/hosts || echo "127.0.0.1 $(hostname)" >> /etc/hosts
echo "      Done."

# --- 1. Setup SSH ---
echo "[1/3] Cau hinh SSH cho tunnel..."
SSHD_CONF="/etc/ssh/sshd_config"
cp "$SSHD_CONF" "${SSHD_CONF}.bak"

# Bat TCP forwarding cho SOCKS proxy
sed -i 's/^#\?AllowTcpForwarding.*/AllowTcpForwarding yes/' "$SSHD_CONF"
sed -i 's/^#\?GatewayPorts.*/GatewayPorts no/' "$SSHD_CONF"
sed -i 's/^#\?PermitTunnel.*/PermitTunnel yes/' "$SSHD_CONF"

# Keep alive - giữ tunnel không bị disconnect
sed -i 's/^#\?ClientAliveInterval.*/ClientAliveInterval 60/' "$SSHD_CONF"
sed -i 's/^#\?ClientAliveCountMax.*/ClientAliveCountMax 10/' "$SSHD_CONF"

systemctl restart sshd
echo "      Done."

# --- 2. Bat IP forwarding ---
echo "[2/3] Bat IP forwarding..."
grep -qF "net.ipv4.ip_forward=1" /etc/sysctl.conf || echo "net.ipv4.ip_forward=1" >> /etc/sysctl.conf
sysctl -p > /dev/null 2>&1
echo "      Done."

# --- 3. Firewall ---
echo "[3/3] Cau hinh firewall..."
apt update -qq && apt install -y ufw > /dev/null 2>&1
ufw allow 22/tcp    # SSH
ufw --force enable
echo "      Done."

VPS_IP=$(curl -s ifconfig.me)

echo ""
echo "================================================"
echo " HOAN THANH!"
echo "================================================"
echo ""
echo " VPS IP: $VPS_IP"
echo ""
echo " Tren may LG (Windows), chay:"
echo "   .\\proxy-on.ps1    # bat proxy"
echo "   .\\proxy-off.ps1   # tat proxy"
echo ""
echo " Kiem tra:"
echo "   sudo journalctl -u sshd -f   # xem SSH log"
echo "   ss -tlnp | grep ssh          # xem SSH port"
echo "================================================"
