# SupplySphere one-command Windows bootstrap. No Docker and no manual .env editing.
$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $Root
Write-Host "`n  SUPPLYSPHERE | LOCAL SETUP`n" -ForegroundColor Cyan

function Fail($message) { Write-Host "ERROR: $message" -ForegroundColor Red; Write-Host "See SETUP-WINDOWS.txt for the exact prerequisite." -ForegroundColor Yellow; exit 1 }

$node = Get-Command node -ErrorAction SilentlyContinue
if (-not $node) { Fail 'Node.js 20+ is required. Install the current LTS from https://nodejs.org, reopen PowerShell, and run this script again.' }
$nodeMajor = [int]((node -p "process.versions.node.split('.')[0]").Trim())
if ($nodeMajor -lt 20) { Fail 'Node.js 20 or newer is required.' }
if (-not (Get-Command npm -ErrorAction SilentlyContinue)) { Fail 'npm was not found. Reinstall Node.js with npm enabled.' }

$pythonCmd = Get-Command py -ErrorAction SilentlyContinue
if (-not $pythonCmd) { $pythonCmd = Get-Command python -ErrorAction SilentlyContinue }
if (-not $pythonCmd) { Fail 'Python 3.10+ is required for planning and analytics. Install it from https://www.python.org/downloads/ and enable Add Python to PATH.' }

$pgService = Get-Service -Name 'postgresql*' -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $pgService) { Fail 'PostgreSQL 14+ was not found as a Windows service. Install PostgreSQL (including command-line tools), then run this script again.' }
if ($pgService.Status -ne 'Running') {
  try { Start-Service -Name $pgService.Name; Start-Sleep -Seconds 3 }
  catch { Fail "Could not start $($pgService.Name). Start the PostgreSQL service from Windows Services (services.msc), then rerun." }
}

$psql = (Get-Command psql -ErrorAction SilentlyContinue).Source
if (-not $psql) {
  $candidate = Get-ChildItem 'C:\Program Files\PostgreSQL\*\bin\psql.exe' -ErrorAction SilentlyContinue | Sort-Object FullName -Descending | Select-Object -First 1
  if ($candidate) { $psql = $candidate.FullName }
}
if (-not $psql) { Fail 'PostgreSQL psql.exe was not found. In the PostgreSQL installer, include Command Line Tools.' }

$secure = Read-Host 'Enter the PostgreSQL postgres-user password (it will be saved only in this local project .env)' -AsSecureString
$ptr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure)
try { $pgPassword = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($ptr) } finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($ptr) }
$env:PGPASSWORD = $pgPassword
$env:PGCONNECT_TIMEOUT = '5'
& $psql -h localhost -p 5432 -U postgres -d postgres -tAc 'SELECT 1' *> $null
if ($LASTEXITCODE -ne 0) { Fail 'Could not connect to PostgreSQL on localhost:5432 as user postgres. Check the password and PostgreSQL port.' }
$dbExists = & $psql -h localhost -p 5432 -U postgres -d postgres -tAc "SELECT 1 FROM pg_database WHERE datname='supplysphere'"
if (-not $dbExists) { & $psql -h localhost -p 5432 -U postgres -d postgres -c 'CREATE DATABASE supplysphere' | Out-Null; if ($LASTEXITCODE -ne 0) { Fail 'Could not create the supplysphere database.' } }

$envFile = Join-Path $Root 'apps\api\.env'
$jwt = $null; $webhookSecret = $null
if (Test-Path $envFile) {
  $existingEnv = Get-Content $envFile
  $jwt = (($existingEnv | Where-Object { $_ -like 'JWT_SECRET=*' } | Select-Object -First 1) -replace '^JWT_SECRET=','')
  $webhookSecret = (($existingEnv | Where-Object { $_ -like 'WEBHOOK_SECRET=*' } | Select-Object -First 1) -replace '^WEBHOOK_SECRET=','')
}
if (-not $jwt -or -not $webhookSecret) {
  $rng = [Security.Cryptography.RandomNumberGenerator]::Create()
  if (-not $jwt) { $bytes = New-Object byte[] 48; $rng.GetBytes($bytes); $jwt = [Convert]::ToBase64String($bytes) }
  if (-not $webhookSecret) { $bytes = New-Object byte[] 32; $rng.GetBytes($bytes); $webhookSecret = [Convert]::ToBase64String($bytes) }
  $rng.Dispose()
}
$dbUrl = "postgresql://postgres:$([uri]::EscapeDataString($pgPassword))@localhost:5432/supplysphere"
@("PORT=4000","DATABASE_URL=$dbUrl","JWT_SECRET=$jwt","JWT_EXPIRES_IN=8h","WEB_ORIGIN=http://localhost:5173","PLANNING_SERVICE_URL=http://127.0.0.1:8000","WEBHOOK_SECRET=$webhookSecret") | Set-Content -Path $envFile -Encoding ASCII
$env:DATABASE_URL = $dbUrl
Remove-Item Env:PGPASSWORD -ErrorAction SilentlyContinue

Write-Host "`n[1/5] Installing Node dependencies..." -ForegroundColor Cyan
npm install
if ($LASTEXITCODE -ne 0) { Fail 'Root npm install failed. Check internet access and retry.' }
npm install --prefix apps/api
if ($LASTEXITCODE -ne 0) { Fail 'API dependency installation failed.' }
npm install --prefix apps/web
if ($LASTEXITCODE -ne 0) { Fail 'Frontend dependency installation failed.' }

Write-Host "`n[2/5] Installing Python dependencies..." -ForegroundColor Cyan
Push-Location (Join-Path $Root 'services\planning')
if (-not (Test-Path '.venv\Scripts\python.exe')) { if ($python -eq 'py -3') { py -3 -m venv .venv } else { python -m venv .venv } }
& '.\.venv\Scripts\python.exe' -m pip install --upgrade pip
& '.\.venv\Scripts\python.exe' -m pip install -r requirements.txt
if ($LASTEXITCODE -ne 0) { Pop-Location; Fail 'Python dependency installation failed.' }
Pop-Location

Write-Host "`n[3/5] Creating database schema..." -ForegroundColor Cyan
npm run migrate --prefix apps/api
if ($LASTEXITCODE -ne 0) { Fail 'Database migration failed. Check PostgreSQL connectivity.' }
Write-Host "`n[4/5] Loading safe demo data..." -ForegroundColor Cyan
npm run seed --prefix apps/api
if ($LASTEXITCODE -ne 0) { Fail 'Database seed failed.' }

Write-Host "`n[5/5] Starting API, website and planning service..." -ForegroundColor Cyan
Start-Process powershell -ArgumentList '-NoExit','-ExecutionPolicy','Bypass','-Command',"Set-Location '$Root'; npm run dev --prefix apps/api"
Start-Process powershell -ArgumentList '-NoExit','-ExecutionPolicy','Bypass','-Command',"Set-Location '$Root'; npm run dev --prefix apps/web"
Start-Process powershell -ArgumentList '-NoExit','-ExecutionPolicy','Bypass','-Command',"Set-Location '$Root\services\planning'; `$env:DATABASE_URL='$dbUrl'; .\.venv\Scripts\python.exe -m uvicorn app.main:app --host 127.0.0.1 --port 8000 --reload"
Start-Sleep -Seconds 3
Write-Host "`nSupplySphere startup commands sent." -ForegroundColor Green
Write-Host 'Website:       http://localhost:5173' -ForegroundColor Green
Write-Host 'API health:    http://localhost:4000/api/health' -ForegroundColor Green
Write-Host 'Planning docs: http://localhost:8000/docs' -ForegroundColor Green
Write-Host "`nDemo login: admin@supplysphere.local  |  Supply@12345" -ForegroundColor Yellow
Write-Host 'Change the demo password before exposing this system to any network.' -ForegroundColor Yellow
Start-Process 'http://localhost:5173'
