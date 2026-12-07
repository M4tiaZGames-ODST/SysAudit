
# ==========================================
# SysAudit
# Sistema de auditoria y diagnostico
# Version: 1.0.0
# ==========================================

$ModulesPath = Join-Path $PSScriptRoot "src"

# Cargar modulos
$Modules = @(
    "SystemInfo.ps1"
    "Storage.ps1"
    "Processes.ps1"
    "Network.ps1"
    "Services.ps1"
    "Security.ps1"
    "Reports.ps1"
    "Maintenance.ps1"
    "RemoteAudit.ps1"
)

Write-Host "`nCargando modulos de SysAudit..." -ForegroundColor Cyan

foreach ($Module in $Modules) {

    $ModulePath = Join-Path $ModulesPath $Module

    if (Test-Path $ModulePath) {
        try {
            . $ModulePath
            Write-Host "[OK] $Module" -ForegroundColor Green
        }
        catch {
            Write-Host "[ERROR] $Module" -ForegroundColor Red
            Write-Host $_.Exception.Message
        }
    }
    else {
        Write-Warning "Modulo no encontrado: $Module"
    }
}

function Show-MainMenu {

    Clear-Host

    Write-Host "========================================"
    Write-Host "                SYSAUDIT"
    Write-Host "========================================"
    Write-Host ""
    Write-Host "1. Informacion del sistema"
    Write-Host "2. Almacenamiento"
    Write-Host "3. Procesos"
    Write-Host "4. Red"
    Write-Host "5. Servicios"
    Write-Host "6. Seguridad"
    Write-Host "7. Generar informe"
    Write-Host "8. Historial de auditorias"
    Write-Host "9. Configuracion de mantenimiento"
    Write-Host "10. Administracion de equipos remotos"
    Write-Host "0. Salir"
    Write-Host "========================================"
}

do {

    Show-MainMenu

    $Option = Read-Host "Seleccione una opcion"

    switch ($Option) {

        "1" {
            Show-SystemInfo
        }

        "2" {
            Show-StorageInfo
        }

        "3" {
            Show-ProcessInfo
        }

        "4" {
            Show-NetworkInfo
        }

        "5" {
            Show-ServiceInfo
        }

        "6" {
            Show-SecurityInfo
        }

        "7" {
            New-SysAuditReport
        }

        "8" {
            Show-AuditHistory
        }

        "9" {
            Show-MaintenanceConfig
        }

        "10" {
            Start-RemoteAudit
        }

        "0" {
            Write-Host "`nCerrando SysAudit..." -ForegroundColor Cyan
        }

        default {
            Write-Host "`nOpcion no valida." -ForegroundColor Red
        }
    }

    if ($Option -ne "0") {
        Read-Host "`nPresione Enter para continuar"
    }

} while ($Option -ne "0")