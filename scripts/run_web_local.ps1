$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot

Write-Host "Iniciando SuperRap Smart Market — Ambiente Web Local..." -ForegroundColor Green

# 1. Backend API (porta 8085)
$apiDir = Join-Path $root "03_PAINEL_ADMIN_BACKEND\api"
Start-Process -FilePath "dart" -ArgumentList "run","bin/server.dart" -WorkingDirectory $apiDir -WindowStyle Minimized

# 2. Servidor Web estatico (Painel Admin :8086 + App Consumidor :8087)
Start-Process -FilePath "dart" -ArgumentList "run","scripts\serve_web.dart" -WorkingDirectory $root -WindowStyle Minimized

Start-Sleep -Seconds 3
Start-Process "http://localhost:8086"
if (Test-Path (Join-Path $root "01_APLICATIVO_CLIENTE\build\web\index.html")) {
  Start-Process "http://localhost:8087"
}

Write-Host "Servidores locais ativos:" -ForegroundColor Cyan
Write-Host "  Backend API (OpenRouter) : http://localhost:8085/health"
Write-Host "  Painel Administrativo    : http://localhost:8086"
Write-Host "  App do Consumidor (Web)  : http://localhost:8087"
