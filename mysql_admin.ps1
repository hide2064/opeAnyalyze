# ============================================================
#  mysql_admin.ps1  --  MySQL 8.4 管理ツール
#
#  Action:
#    (none / menu) -- 対話メニュー
#    setup         -- MySQL 初回セットアップ（初期化 + サービス登録）
#    fix           -- データディレクトリ再初期化 + パスワード設定
#    reset         -- skip-grant-tables 方式でパスワードリセット
#    initfile      -- init-file 方式でパスワードリセット
# ============================================================
param([string]$Action = "")

$MYSQL_BIN  = "C:\Program Files\MySQL\MySQL Server 8.4\bin"
$MYSQL_DATA = "C:\MySQLData"
$MY_INI     = "C:\Program Files\MySQL\MySQL Server 8.4\my.ini"
$mysqld     = "$MYSQL_BIN\mysqld.exe"
$mysqlCli   = "$MYSQL_BIN\mysql.exe"
$mysqladmin = "$MYSQL_BIN\mysqladmin.exe"

# ── メニュー ────────────────────────────────────────────────
function Show-Menu {
    Write-Host ""
    Write-Host "===== MySQL 8.4 Admin Tool =====" -ForegroundColor Cyan
    Write-Host "  1) setup    -- 初回セットアップ（初期化 + サービス登録）"
    Write-Host "  2) fix      -- データディレクトリ再初期化 + パスワード設定"
    Write-Host "  3) reset    -- skip-grant-tables 方式でパスワードリセット"
    Write-Host "  4) initfile -- init-file 方式でパスワードリセット"
    Write-Host "  q) 終了"
    Write-Host ""
    $choice = Read-Host "選択"
    switch ($choice) {
        "1" { Invoke-Setup }
        "2" { Invoke-Fix }
        "3" { Invoke-Reset }
        "4" { Invoke-InitFile }
        "q" { exit 0 }
        default { Write-Host "無効な選択です。" -ForegroundColor Yellow; Show-Menu }
    }
}

# ── 1. 初回セットアップ ────────────────────────────────────
function Invoke-Setup {
    Write-Host ""
    Write-Host "[1/4] Initializing MySQL data directory..." -ForegroundColor Cyan
    & $mysqld --initialize --console
    if ($LASTEXITCODE -ne 0) {
        Write-Host "  [WARN] Already initialized or error. Continuing..." -ForegroundColor Yellow
    }

    Write-Host "[2/4] Installing MySQL84 as a Windows service..." -ForegroundColor Cyan
    & $mysqld --install MySQL84
    if ($LASTEXITCODE -ne 0) {
        Write-Host "  [WARN] Service may already exist. Continuing..." -ForegroundColor Yellow
    }

    Write-Host "[3/4] Starting MySQL service..." -ForegroundColor Cyan
    net start MySQL84

    Write-Host "[4/4] Done." -ForegroundColor Green
    Write-Host ""
    Write-Host "*** IMPORTANT ***" -ForegroundColor Yellow
    Write-Host "A temporary root password was generated. Check the output above for:"
    Write-Host "  [Note] A temporary password is generated for root@localhost: XXXXXXXXXX"
    Write-Host ""
    Write-Host "Then run this to change password and create DB:"
    Write-Host "  $mysqlCli -u root -p"
    Write-Host "  ALTER USER 'root'@'localhost' IDENTIFIED BY 'password';"
    Write-Host "  CREATE DATABASE IF NOT EXISTS cellularAnylyze CHARACTER SET utf8mb4;"
    Write-Host "  exit"
}

# ── 2. データディレクトリ再初期化 ─────────────────────────
function Invoke-Fix {
    Write-Host ""
    Write-Host "[1/5] Stopping all mysqld processes..." -ForegroundColor Cyan
    net stop MySQL84 2>$null
    Start-Sleep -Seconds 2
    Get-Process mysqld -ErrorAction SilentlyContinue | Stop-Process -Force
    Start-Sleep -Seconds 2

    Write-Host "[2/5] Re-initializing data directory (insecure)..." -ForegroundColor Cyan
    if (Test-Path $MYSQL_DATA) {
        Remove-Item "$MYSQL_DATA\*" -Recurse -Force -ErrorAction SilentlyContinue
    }
    New-Item -ItemType Directory -Path $MYSQL_DATA -Force | Out-Null
    icacls $MYSQL_DATA /grant "SYSTEM:(OI)(CI)F" /grant "Administrators:(OI)(CI)F" /T /Q | Out-Null
    & $mysqld --initialize-insecure --datadir=$MYSQL_DATA --console 2>&1 |
        ForEach-Object { Write-Host "  $_" }

    Write-Host "[3/5] Writing my.ini..." -ForegroundColor Cyan
    $ini = "[mysqld]`r`ndatadir=$MYSQL_DATA`r`n"
    [System.IO.File]::WriteAllText($MY_INI, $ini, [System.Text.Encoding]::ASCII)

    Write-Host "[4/5] Starting MySQL service..." -ForegroundColor Cyan
    net start MySQL84
    Start-Sleep -Seconds 5
    $svc = Get-Service -Name MySQL84 -ErrorAction SilentlyContinue
    if ($svc.Status -ne "Running") {
        Write-Host "ERROR: MySQL did not start. Check $MYSQL_DATA\*.err" -ForegroundColor Red
        exit 1
    }

    Write-Host "[5/5] Setting root password and creating database..." -ForegroundColor Cyan
    $sql = "ALTER USER 'root'@'localhost' IDENTIFIED BY 'password'; " +
           "CREATE DATABASE IF NOT EXISTS cellularAnylyze CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci; " +
           "FLUSH PRIVILEGES;"
    & $mysqlCli -u root --connect-expired-password -e $sql 2>&1 | Write-Host
    $verify = & $mysqlCli -u root -ppassword -e "SHOW DATABASES;" 2>&1
    Write-Host $verify
    if ("$verify" -match "cellularAnylyze") {
        Write-Host "`nSUCCESS: MySQL ready. Password=password, DB=cellularAnylyze" -ForegroundColor Green
    } else {
        Write-Host "WARN: Check output above." -ForegroundColor Yellow
    }
}

# ── 3. skip-grant-tables 方式リセット ──────────────────────
function Invoke-Reset {
    Write-Host ""
    Write-Host "[1/3] Stopping MySQL service..." -ForegroundColor Cyan
    net stop MySQL84

    Write-Host "[2/3] Starting mysqld without auth (skip-grant-tables)..." -ForegroundColor Cyan
    Start-Process -FilePath $mysqld -ArgumentList "--skip-grant-tables --skip-networking" -NoNewWindow
    Start-Sleep -Seconds 3

    Write-Host "[3/3] Resetting root password and creating DB..." -ForegroundColor Cyan
    $sql = "FLUSH PRIVILEGES; " +
           "ALTER USER 'root'@'localhost' IDENTIFIED BY 'password'; " +
           "CREATE DATABASE IF NOT EXISTS cellularAnylyze CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci; " +
           "FLUSH PRIVILEGES;"
    & $mysqlCli -u root --connect-expired-password -e $sql 2>&1 | Write-Host

    Write-Host "Stopping temporary instance and restarting service..." -ForegroundColor Cyan
    & $mysqladmin -u root shutdown 2>$null
    Start-Sleep -Seconds 2
    net start MySQL84
    Start-Sleep -Seconds 2

    $verify = & $mysqlCli -u root -ppassword -e "SHOW DATABASES;" 2>&1
    Write-Host $verify
    if ("$verify" -match "cellularAnylyze") {
        Write-Host "`nSUCCESS: Password=password, DB=cellularAnylyze" -ForegroundColor Green
    } else {
        Write-Host "WARN: Check output above." -ForegroundColor Yellow
    }
}

# ── 4. init-file 方式リセット ──────────────────────────────
function Invoke-InitFile {
    $dataDir  = "C:\Program Files\MySQL\MySQL Server 8.4\data"
    $initFile = "C:\mysql_reset.sql"

    Write-Host ""
    Write-Host "[1/5] Fixing my.ini..." -ForegroundColor Cyan
    $ini = "[mysqld]`r`ndatadir=`"$dataDir`"`r`n"
    [System.IO.File]::WriteAllText($MY_INI, $ini, [System.Text.Encoding]::ASCII)

    Write-Host "[2/5] Restarting MySQL84 service..." -ForegroundColor Cyan
    Stop-Service -Name MySQL84 -Force -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 2
    Start-Service -Name MySQL84
    Start-Sleep -Seconds 4
    $svc = Get-Service -Name MySQL84
    if ($svc.Status -ne "Running") {
        Write-Host "ERROR: MySQL service failed to start. Check Windows Event Viewer." -ForegroundColor Red
        exit 1
    }

    Write-Host "[3/5] Creating reset SQL file..." -ForegroundColor Cyan
    $sql = "ALTER USER 'root'@'localhost' IDENTIFIED WITH caching_sha2_password BY 'password';`r`n" +
           "CREATE DATABASE IF NOT EXISTS cellularAnylyze CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;`r`n" +
           "FLUSH PRIVILEGES;`r`n"
    [System.IO.File]::WriteAllText($initFile, $sql, [System.Text.Encoding]::ASCII)

    Write-Host "[4/5] Applying reset via init-file (service restart)..." -ForegroundColor Cyan
    $iniWithInit = "[mysqld]`r`ndatadir=`"$dataDir`"`r`ninit-file=`"$initFile`"`r`n"
    [System.IO.File]::WriteAllText($MY_INI, $iniWithInit, [System.Text.Encoding]::ASCII)
    Restart-Service -Name MySQL84
    Start-Sleep -Seconds 5

    # init-file を除去して再起動
    [System.IO.File]::WriteAllText($MY_INI, $ini, [System.Text.Encoding]::ASCII)
    Remove-Item $initFile -ErrorAction SilentlyContinue
    Restart-Service -Name MySQL84
    Start-Sleep -Seconds 4

    Write-Host "[5/5] Verifying connection..." -ForegroundColor Cyan
    $verify = & $mysqlCli -u root -ppassword -e "SHOW DATABASES;" 2>&1
    Write-Host $verify
    if ("$verify" -match "cellularAnylyze") {
        Write-Host "`nSUCCESS: Password reset complete." -ForegroundColor Green
    } else {
        Write-Host "WARN: Check output above." -ForegroundColor Yellow
    }
}

# ── エントリポイント ────────────────────────────────────────
switch ($Action.ToLower()) {
    "setup"    { Invoke-Setup }
    "fix"      { Invoke-Fix }
    "reset"    { Invoke-Reset }
    "initfile" { Invoke-InitFile }
    default    { Show-Menu }
}
