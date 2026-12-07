
# ==========================================
# SysAudit - Maintenance
# Configuracion de mantenimiento
# Version: 1.0.0
# ==========================================

function Show-MaintenanceConfig {

    Write-Host "`n=== CONFIGURACION DE MANTENIMIENTO ===" -ForegroundColor Cyan

    $ProjectRoot = Split-Path -Parent $PSScriptRoot
    $ConfigDirectory = Join-Path $ProjectRoot "config"
    $ConfigPath = Join-Path $ConfigDirectory "maintenance.json"
    $ReportsPath = Join-Path $ProjectRoot "reports"

    # Crear directorio de configuracion
    if (-not (Test-Path $ConfigDirectory)) {
        New-Item -Path $ConfigDirectory -ItemType Directory -Force |
            Out-Null
    }

    # Cargar configuracion
    if (Test-Path $ConfigPath) {
        try {
            $Config = Get-Content $ConfigPath -Raw |
                ConvertFrom-Json -ErrorAction Stop

            $Interval = [int]$Config.IntervalDays
        }
        catch {
            Write-Warning "Configuracion dañada. Se utilizara el valor predeterminado."
            $Interval = 30
        }
    }
    else {
        $Interval = 30
    }

    # Buscar la ultima auditoria
    $LastReport = $null

    if (Test-Path $ReportsPath) {
        $LastReport = Get-ChildItem $ReportsPath -File |
            Where-Object {
                $_.Extension -in @(".txt", ".html")
            } |
            Sort-Object LastWriteTime -Descending |
            Select-Object -First 1
    }

    Write-Host "`nFrecuencia actual: cada $Interval dias"

    if ($LastReport) {

        $LastAudit = $LastReport.LastWriteTime
        $NextAudit = $LastAudit.AddDays($Interval)
        $RemainingDays = [math]::Ceiling(
            ($NextAudit - (Get-Date)).TotalDays
        )

        Write-Host "Ultima auditoria: $LastAudit"
        Write-Host "Proxima auditoria: $NextAudit"

        if ($RemainingDays -gt 0) {
            Write-Host "Estado: Faltan $RemainingDays dias." -ForegroundColor Green
        }
        else {
            Write-Host "Estado: Auditoria pendiente." -ForegroundColor Red
        }
    }
    else {
        Write-Host "Ultima auditoria: No hay informes registrados."
        Write-Host "Estado: Se recomienda realizar la primera auditoria." -ForegroundColor Yellow
    }

    Write-Host "`n----------------------------------------"
    Write-Host "1. Cada 7 dias"
    Write-Host "2. Cada 15 dias"
    Write-Host "3. Cada 30 dias"
    Write-Host "4. Cada 60 dias"
    Write-Host "5. Cada 90 dias"
    Write-Host "0. Volver"

    $Option = Read-Host "`nSeleccione una frecuencia"

    $NewInterval = switch ($Option) {
        "1" { 7 }
        "2" { 15 }
        "3" { 30 }
        "4" { 60 }
        "5" { 90 }
        default { $null }
    }

    if ($Option -eq "0") {
        return
    }

    if ($null -eq $NewInterval) {
        Write-Warning "Opcion no valida."
        return
    }

    # Guardar configuracion
    $NewConfig = [PSCustomObject]@{
        IntervalDays = $NewInterval
        UpdatedAt = (Get-Date).ToString("o")
    }

    $NewConfig |
        ConvertTo-Json |
        Set-Content -Path $ConfigPath -Encoding utf8

    Write-Host "`nConfiguracion guardada correctamente." -ForegroundColor Green
    Write-Host "Nueva frecuencia: cada $NewInterval dias."
}