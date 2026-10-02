# proxy-on.ps1 - Kich hoat SSH tunnel SOCKS5 qua VPS
# Traffic encrypted, bypass DPI

$VPS_IP   = "103.137.184.242"
$VPS_USER = "root"
$SOCKS_PORT = 1080

# --- 1. Mo SSH tunnel (SOCKS5 proxy) ---
$existing = Get-Process ssh -ErrorAction SilentlyContinue | Where-Object {
    $_.CommandLine -match "$SOCKS_PORT"
}
if ($existing) {
    Write-Host "[!] SSH tunnel da dang chay (PID: $($existing.Id))" -ForegroundColor Yellow
} else {
    # Kiem tra login bang key duoc chua (khong hoi pass, timeout 10s)
    $keyPath = "$env:USERPROFILE\.ssh\id_ed25519"
    ssh -o BatchMode=yes -o ConnectTimeout=10 -o StrictHostKeyChecking=no $VPS_USER@$VPS_IP "exit" 2>$null
    if ($LASTEXITCODE -ne 0) {
        if (-not (Test-Path $keyPath)) {
            Write-Host "[!] Chua co SSH key. Dang tao key..." -ForegroundColor Yellow
            ssh-keygen -t ed25519 -f $keyPath -N '""'
        }
        Write-Host "[!] Key chua co tren VPS. Nhap password VPS de copy key (chi can 1 lan):" -ForegroundColor Yellow
        type "$keyPath.pub" | ssh -o StrictHostKeyChecking=no $VPS_USER@$VPS_IP "mkdir -p ~/.ssh; cat >> ~/.ssh/authorized_keys; chmod 700 ~/.ssh; chmod 600 ~/.ssh/authorized_keys"
        if ($LASTEXITCODE -ne 0) {
            Write-Host "[ERR] Copy key that bai (sai password hoac VPS chan root login)" -ForegroundColor Red
            exit 1
        }
        # Xac nhan lai login bang key
        ssh -o BatchMode=yes -o ConnectTimeout=10 $VPS_USER@$VPS_IP "exit" 2>$null
        if ($LASTEXITCODE -ne 0) {
            Write-Host "[ERR] Van khong login duoc bang key. Kiem tra PermitRootLogin / PubkeyAuthentication tren VPS" -ForegroundColor Red
            exit 1
        }
        Write-Host "[OK] SSH key da duoc copy len VPS" -ForegroundColor Green
    }

    Write-Host "[..] Dang mo SSH tunnel..." -ForegroundColor Yellow
    Start-Process ssh -ArgumentList "-D", "$SOCKS_PORT", "-N", "-o", "StrictHostKeyChecking=no", "$VPS_USER@$VPS_IP" -WindowStyle Hidden
    Start-Sleep -Seconds 3

    # Kiem tra tunnel da mo chua
    $test = Test-NetConnection -ComputerName 127.0.0.1 -Port $SOCKS_PORT -WarningAction SilentlyContinue
    if ($test.TcpTestSucceeded) {
        Write-Host "[OK] SSH tunnel da mo tai 127.0.0.1:$SOCKS_PORT" -ForegroundColor Green
    } else {
        Write-Host "[ERR] Khong mo duoc SSH tunnel!" -ForegroundColor Red
        exit 1
    }
}

# --- 2. Set proxy cho terminal ---
$env:HTTP_PROXY  = "socks5://127.0.0.1:$SOCKS_PORT"
$env:HTTPS_PROXY = "socks5://127.0.0.1:$SOCKS_PORT"
$env:NO_PROXY    = "localhost,127.0.0.1"

# --- 3. Set SOCKS proxy cho he thong (browser) ---
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Internet Settings" /v ProxyEnable /t REG_DWORD /d 1 /f | Out-Null
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Internet Settings" /v ProxyServer /t REG_SZ /d "socks=127.0.0.1:$SOCKS_PORT" /f | Out-Null
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Internet Settings" /v ProxyOverride /t REG_SZ /d "localhost;127.0.0.1;<local>" /f | Out-Null
reg delete "HKCU\Software\Microsoft\Windows\CurrentVersion\Internet Settings" /v AutoConfigURL /f 2>$null | Out-Null

# Buoc Windows ap dung ngay
$signature = '[DllImport("wininet.dll")] public static extern bool InternetSetOption(IntPtr hInternet, int dwOption, IntPtr lpBuffer, int lpdwBufferLength);'
$type = Add-Type -MemberDefinition $signature -Name WinINet -Namespace WinINet -PassThru
$type::InternetSetOption([IntPtr]::Zero, 39, [IntPtr]::Zero, 0) | Out-Null
$type::InternetSetOption([IntPtr]::Zero, 37, [IntPtr]::Zero, 0) | Out-Null

Write-Host "" -ForegroundColor Green
Write-Host "[OK] Proxy SOCKS5 da kich hoat" -ForegroundColor Green
Write-Host "[->] SSH tunnel: 127.0.0.1:$SOCKS_PORT -> $VPS_IP" -ForegroundColor Cyan
Write-Host "[->] Tat ca traffic (browser + terminal) di qua VPS" -ForegroundColor Cyan
Write-Host "[!]  Dung proxy-off.ps1 de tat" -ForegroundColor Yellow
