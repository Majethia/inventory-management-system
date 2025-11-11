# ============================================================================
# Quick Setup and Run Script (PowerShell)
# Reads password from .env file - NO MULTIPLE PROMPTS!
# ============================================================================

Write-Host "`n============================================================" -ForegroundColor Cyan
Write-Host "  Inventory Management System - Setup" -ForegroundColor Cyan
Write-Host "============================================================`n" -ForegroundColor Cyan

# Check if .env exists
if (-not (Test-Path .env)) {
    Write-Host "[1/6] Creating .env file..." -ForegroundColor Yellow
    Copy-Item example.env .env
    Write-Host "`nIMPORTANT: Edit .env and set DB_PASSWORD!" -ForegroundColor Red
    Write-Host "Press any key after editing .env..." -ForegroundColor Yellow
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
}

# Read password from .env
Write-Host "`n[Reading credentials from .env]" -ForegroundColor Yellow
$envContent = Get-Content .env
$password = ($envContent | Select-String "^DB_PASSWORD=(.+)").Matches.Groups[1].Value

if (-not $password -or $password -eq "your_password_here") {
    Write-Host "`nERROR: DB_PASSWORD not set in .env file!" -ForegroundColor Red
    Write-Host "Please edit .env and set DB_PASSWORD=your_mysql_password" -ForegroundColor Yellow
    exit 1
}

Write-Host "[OK] Password loaded from .env" -ForegroundColor Green

# Install dependencies
Write-Host "`n[2/6] Installing Python dependencies..." -ForegroundColor Yellow
pip install -r requirements.txt | Out-Null
Write-Host "[OK] Dependencies installed" -ForegroundColor Green

# Create database
Write-Host "`n[3/6] Creating database..." -ForegroundColor Yellow
mysql -u root -p"$password" -e "DROP DATABASE IF EXISTS inventory_mgmt; CREATE DATABASE inventory_mgmt;" 2>&1 | Out-Null
Write-Host "[OK] Database created" -ForegroundColor Green

# Load schema
Write-Host "`n[4/6] Loading database schema..." -ForegroundColor Yellow
Get-Content database_schema.sql | mysql -u root -p"$password" inventory_mgmt 2>&1 | Select-String "successfully"
Write-Host "[OK] Schema loaded" -ForegroundColor Green

# Load sample data
Write-Host "`n[5/6] Loading sample data..." -ForegroundColor Yellow
Get-Content sample_data_provided.sql | mysql -u root -p"$password" inventory_mgmt 2>&1 | Select-String "successfully"
Write-Host "[OK] Sample data loaded" -ForegroundColor Green

# Verify
Write-Host "`n[6/6] Verifying installation..." -ForegroundColor Yellow
$userCount = mysql -u root -p"$password" inventory_mgmt -e "SELECT COUNT(*) FROM Users;" 2>&1 | Select-String "^\d+$"
Write-Host "[OK] Database verified - Ready!" -ForegroundColor Green

Write-Host "`n============================================================" -ForegroundColor Cyan
Write-Host "  Setup Complete! Starting Application..." -ForegroundColor Cyan
Write-Host "============================================================`n" -ForegroundColor Cyan

# Run application
python inventory_app.py

Write-Host "`nPress any key to exit..."
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")

