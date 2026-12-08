
# ==========================================
# SysAudit
# Sistema de auditoria y diagnostico
# Version: 1.3.0
# ==========================================

$ErrorActionPreference = "Stop"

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
# DEFINICION DE MODULOS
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

# ==========================================
# CONTROL DE ESTADOS
# ==========================================

$ModuleStatus = @{}

foreach ($Module in $Modules) {

    $ModuleStatus[$Module] = [PSCustomObject]@{
        EstadoCarga    = "Pendiente"
        EstadoEjecucion = "No ejecutado"
        ErrorCarga     = $null
        ErrorEjecucion = $null
    }
}

# ==========================================
# CARGAR MODULOS
# ==========================================

Write-Host "`nCargando modulos de SysAudit..." -ForegroundColor Cyan

foreach ($Module in $Modules) {

    $ModulePath = Join-Path $ModulesPath $Module

    if (-not (Test-Path $ModulePath)) {

        $ModuleStatus[$Module].EstadoCarga = "Omitido"

        Write-Host "[OMITIDO] $Module" -ForegroundColor Yellow

        Write-SysAuditLog `
            -Level WARNING `
            -Message "Modulo no encontrado: $Module"

        continue
    }

    try {

        . $ModulePath

        $ModuleStatus[$Module].EstadoCarga = "Cargado"

        Write-Host "[OK] $Module" -ForegroundColor Green

        Write-SysAuditLog `
            -Level SUCCESS `
            -Message "Modulo cargado: $Module"
    }
    catch {

        $ModuleStatus[$Module].EstadoCarga = "Fallido"
        $ModuleStatus[$Module].ErrorCarga = $_.Exception.Message

        Write-Host "[ERROR] $Module" -ForegroundColor Red
        Write-Host $_.Exception.Message -ForegroundColor Red

        Write-SysAuditLog `
            -Level ERROR `
            -Message "Error al cargar ${Module}: $($_.Exception.Message)"
    }
}

# ==========================================
# EJECUTAR MODULOS DE FORMA CONTROLADA
# ==========================================

function Invoke-SysAuditModule {

    param(
        [Parameter(Mandatory)]
        [string]$ModuleName,

        [Parameter(Mandatory)]
        [scriptblock]$Action
    )

    if (-not $ModuleStatus.ContainsKey($ModuleName)) {
        throw "El modulo no esta registrado: $ModuleName"
    }

    $Module = $ModuleStatus[$ModuleName]

    if ($Module.EstadoCarga -ne "Cargado") {

        Write-Warning "No se puede ejecutar $ModuleName porque no se cargo correctamente."

        Write-SysAuditLog `
            -Level WARNING `
            -Message "Ejecucion omitida: $ModuleName. Estado de carga: $($Module.EstadoCarga)"

        return
    }

    try {

        Write-SysAuditLog `
            -Level INFO `
            -Message "Iniciando ejecucion del modulo: $ModuleName"

        & $Action

        $Module.EstadoEjecucion = "Ejecutado"

        Write-SysAuditLog `
            -Level SUCCESS `
            -Message "Modulo ejecutado correctamente: $ModuleName"
    }
    catch {

        $Module.EstadoEjecucion = "Fallido"
        $Module.ErrorEjecucion = $_.Exception.Message

        Write-SysAuditLog `
            -Level ERROR `
            -Message "Error al ejecutar ${ModuleName}: $($_.Exception.Message)"

        Write-Host "`nError al ejecutar el modulo." -ForegroundColor Red
        Write-Host $_.Exception.Message -ForegroundColor Red
    }
    finally {

        Write-SysAuditLog `
            -Level INFO `
            -Message "Finalizada la ejecucion del modulo: $ModuleName"
    }
}

# ==========================================
# ESTADO DE LOS MODULOS
# ==========================================

function Show-ModuleStatus {

    Write-Host "`n==========================================" -ForegroundColor Cyan
    Write-Host "          ESTADO DE LOS MODULOS"
    Write-Host "==========================================" -ForegroundColor Cyan

    $StatusTable = foreach ($Module in $Modules) {

        $Status = $ModuleStatus[$Module]

        [PSCustomObject]@{
            Modulo          = $Module
            EstadoCarga     = $Status.EstadoCarga
            EstadoEjecucion = $Status.EstadoEjecucion
            ErrorCarga      = $Status.ErrorCarga
            ErrorEjecucion  = $Status.ErrorEjecucion
        }
    }

    $StatusTable | Format-Table -AutoSize -Wrap

    $Loaded = @($ModuleStatus.Values | Where-Object {
        $_.EstadoCarga -eq "Cargado"
    }).Count

    $LoadFailed = @($ModuleStatus.Values | Where-Object {
        $_.EstadoCarga -eq "Fallido"
    }).Count

    $Executed = @($ModuleStatus.Values | Where-Object {
        $_.EstadoEjecucion -eq "Ejecutado"
    }).Count

    $Skipped = @($ModuleStatus.Values | Where-Object {
        $_.EstadoEjecucion -eq "No ejecutado" -or
        $_.EstadoCarga -eq "Omitido"
    }).Count

    $ExecutionFailed = @($ModuleStatus.Values | Where-Object {
        $_.EstadoEjecucion -eq "Fallido"
    }).Count

    Write-Host "=========================================="
    Write-Host "RESUMEN"
    Write-Host "=========================================="

    Write-Host "Modulos cargados:          $Loaded" -ForegroundColor Green
    Write-Host "Errores de carga:          $LoadFailed" -ForegroundColor Red
    Write-Host "Modulos ejecutados:        $Executed" -ForegroundColor Green
    Write-Host "Modulos omitidos:          $Skipped" -ForegroundColor Yellow
    Write-Host "Errores de ejecucion:      $ExecutionFailed" -ForegroundColor Red

    Write-SysAuditLog `
        -Level INFO `
        -Message "Estado de modulos consultado. Cargados: $Loaded. Errores de carga: $LoadFailed. Ejecutados: $Executed. Omitidos: $Skipped. Errores de ejecucion: $ExecutionFailed."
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
    Write-Host "12. Estado de los modulos"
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

        Write-SysAuditLog `
            -Level INFO `
            -Message "Opcion seleccionada: $Option"

        switch ($Option) {

            "1" {
                Invoke-SysAuditModule -ModuleName "SystemInfo.ps1" -Action {
                    Show-SystemInfo
                }
            }

            "2" {
                Invoke-SysAuditModule -ModuleName "Storage.ps1" -Action {
                    Show-StorageInfo
                }
            }

            "3" {
                Invoke-SysAuditModule -ModuleName "Processes.ps1" -Action {
                    Show-ProcessInfo
                }
            }

            "4" {
                Invoke-SysAuditModule -ModuleName "Network.ps1" -Action {
                    Show-NetworkInfo
                }
            }

            "5" {
                Invoke-SysAuditModule -ModuleName "Services.ps1" -Action {
                    Show-ServiceInfo
                }
            }

            "6" {
                Invoke-SysAuditModule -ModuleName "Security.ps1" -Action {
                    Show-SecurityInfo
                }
            }

            "7" {
                Invoke-SysAuditModule -ModuleName "Reports.ps1" -Action {
                    New-SysAuditReport
                }
            }

            "8" {
                Invoke-SysAuditModule -ModuleName "Reports.ps1" -Action {
                    Show-AuditHistory
                }
            }

            "9" {
                Invoke-SysAuditModule -ModuleName "Maintenance.ps1" -Action {
                    Show-MaintenanceConfig
                }
            }

            "10" {
                Invoke-SysAuditModule -ModuleName "RemoteAudit.ps1" -Action {
                    Start-RemoteAudit
                }
            }

            "11" {
                Show-SysAuditLog
            }

            "12" {
                Show-ModuleStatus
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

    } while ($Option -ne "0")

}
catch {

    Write-Host "`nError general en SysAudit." -ForegroundColor Red
    Write-Host $_.Exception.Message -ForegroundColor Red

    Write-SysAuditLog `
        -Level ERROR `
        -Message "Error general del sistema: $($_.Exception.Message)"
}
finally {

    Write-Host "`nFinalizando SysAudit..." -ForegroundColor Cyan

    try {

        Show-ModuleStatus

        Write-SysAuditLog `
            -Level INFO `
            -Message "Proceso de finalizacion ejecutado."

        Complete-SysAuditLog
    }
    catch {

        Write-Host "Error durante la finalizacion: $($_.Exception.Message)" -ForegroundColor Red
    }
}