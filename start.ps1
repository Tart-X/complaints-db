$ErrorActionPreference='Stop'
Set-Location $PSScriptRoot
if (!(Test-Path .env)) { "POSTGRES_PASSWORD=$([guid]::NewGuid().ToString('N'))" | Set-Content -Encoding ascii .env }
docker compose up -d --wait
if ($LASTEXITCODE) {throw 'Docker failed'}
python -m venv .venv
if ($LASTEXITCODE) {throw 'Python failed'}
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
if ($LASTEXITCODE) {throw 'pip failed'}
.\.venv\Scripts\python.exe python/db_access.py setup
if ($LASTEXITCODE) {throw 'Setup failed'}
