# proxy-off.ps1 - Tat SSH tunnel va proxy

# --- 1. Kill SSH tunnel ---
$sshProcs = Get-Process ssh -ErrorAction SilentlyContinue
if ($sshProcs) {
    $sshProcs | Stop-Process -Force
    Write-Host "[OK] Da dong SSH tunnel" -ForegroundColor Green
} else {
    Write-Host "[!] Khong co SSH tunnel nao dang chay" -ForegroundColor Yellow
}

# --- 2. Xoa proxy khoi terminal ---
Remove-Item Env:HTTP_PROXY  -ErrorAction SilentlyContinue
Remove-Item Env:HTTPS_PROXY -ErrorAction SilentlyContinue
Remove-Item Env:NO_PROXY    -ErrorAction SilentlyContinue

# --- 3. Tat proxy he thong ---
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Internet Settings" /v ProxyEnable /t REG_DWORD /d 0 /f | Out-Null
reg delete "HKCU\Software\Microsoft\Windows\CurrentVersion\Internet Settings" /v ProxyServer /f 2>$null | Out-Null
reg delete "HKCU\Software\Microsoft\Windows\CurrentVersion\Internet Settings" /v ProxyOverride /f 2>$null | Out-Null
reg delete "HKCU\Software\Microsoft\Windows\CurrentVersion\Internet Settings" /v AutoConfigURL /f 2>$null | Out-Null

# Buoc Windows ap dung ngay
$signature = '[DllImport("wininet.dll")] public static extern bool InternetSetOption(IntPtr hInternet, int dwOption, IntPtr lpBuffer, int lpdwBufferLength);'
$type = Add-Type -MemberDefinition $signature -Name WinINet -Namespace WinINet -PassThru
$type::InternetSetOption([IntPtr]::Zero, 39, [IntPtr]::Zero, 0) | Out-Null
$type::InternetSetOption([IntPtr]::Zero, 37, [IntPtr]::Zero, 0) | Out-Null

Write-Host "[OK] Proxy da tat, ket noi truc tiep" -ForegroundColor Cyan
