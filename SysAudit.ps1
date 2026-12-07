
# ==========================================
# SysAudit
# Sistema de auditoria y diagnostico
# Version: 1.1.0
# ==========================================

$ModulesPath = Join-Path $PSScriptRoot "src"

# ==========================================
# CARGAR SISTEMA DE REGISTROS
# ==========================================

$LoggingPath = Join-Path $ModulesPath "Logging.ps1"

if (-not (Test-Path $LoggingPath)) {
    Write-Error "No se encontro Logging.ps1. No se puede iniciar SysAudit."
    throw "Modulo de registros no disponible."
}

try {
    . $LoggingPath

    # Comprobar que las funciones necesarias existen
    $RequiredLoggingFunctions = @(
        "Initialize-SysAuditLog"
        "Write-SysAuditLog"
        "Complete-SysAuditLog"
        "Show-SysAuditLog"
    )

    foreach ($Function in $RequiredLoggingFunctions) {
        if (-not (Get-Command $Function -ErrorAction SilentlyContinue)) {
            throw "No se encontro la funcion requerida: $Function"
        }
    }

    Initialize-SysAuditLog

    Write-SysAuditLog -Level INFO -Message "Sistema SysAudit iniciado."

}
catch {
    Write-Error "Error al iniciar el sistema de registros: $($_.Exception.Message)"
    throw
}

# ==========================================
# CARGAR LOS DEMAS MODULOS
# ==========================================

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

            Write-SysAuditLog `
                -Level SUCCESS `
                -Message "Modulo cargado: $Module"
        }
        catch {
            Write-Host "[ERROR] $Module" -ForegroundColor Red
            Write-Host $_.Exception.Message

            Write-SysAuditLog `
                -Level ERROR `
                -Message "Error al cargar ${Module}: $($_.Exception.Message)"
        }
    }
    else {
        Write-Warning "Modulo no encontrado: $Module"

        Write-SysAuditLog `
            -Level WARNING `
            -Message "Modulo no encontrado: $Module"
    }
}

# ==========================================
# MENU PRINCIPAL
# ==========================================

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
    Write-Host "11. Ver registro de actividad"
    Write-Host "0. Salir"
    Write-Host "========================================"
}

# ==========================================
# EJECUCION PRINCIPAL
# ==========================================

try {

    do {

        Show-MainMenu

        $Option = Read-Host "Seleccione una opcion"

        try {

            Write-SysAuditLog `
                -Level INFO `
                -Message "Opcion seleccionada: $Option"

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

                "11" {
                    Show-SysAuditLog
                }

                "0" {
                    Write-Host "`nCerrando SysAudit..." -ForegroundColor Cyan

                    Write-SysAuditLog `
                        -Level INFO `
                        -Message "El usuario solicito cerrar SysAudit."
                }

                default {
                    Write-Host "`nOpcion no valida." -ForegroundColor Red

                    Write-SysAuditLog `
                        -Level WARNING `
                        -Message "Opcion no valida: $Option"
                }
            }

            if ($Option -ne "0") {
                Read-Host "`nPresione Enter para continuar"
            }

        }
        catch {

            Write-Host "`nSe produjo un error durante la ejecucion." -ForegroundColor Red
            Write-Host $_.Exception.Message -ForegroundColor Red

            Write-SysAuditLog `
                -Level ERROR `
                -Message "Error en la opcion ${Option}: $($_.Exception.Message)"
        }

    } while ($Option -ne "0")

}
finally {

    # Se ejecuta incluso si ocurre un error durante el menu

    Complete-SysAuditLog

}