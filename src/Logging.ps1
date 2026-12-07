
# ==========================================
# SysAudit - Logging
# Sistema de registros persistentes
# Version: 1.0.0
# ==========================================

$script:SysAuditProjectRoot = Split-Path -Parent $PSScriptRoot

$script:SysAuditLogDirectory = Join-Path `
    $script:SysAuditProjectRoot "logs"

$script:SysAuditLogPath = Join-Path `
    $script:SysAuditLogDirectory "SysAudit.log"

$script:SysAuditStartTime = $null


function Initialize-SysAuditLog {

    try {

        if (-not (Test-Path $script:SysAuditLogDirectory)) {

            New-Item `
                -Path $script:SysAuditLogDirectory `
                -ItemType Directory `
                -Force `
                -ErrorAction Stop |
                Out-Null
        }

        $script:SysAuditStartTime = Get-Date

        $User = if ($env:USERNAME) {
            $env:USERNAME
        }
        elseif ($env:USER) {
            $env:USER
        }
        else {
            [Environment]::UserName
        }

        $Computer = [Environment]::MachineName

        $OS = [System.Runtime.InteropServices.RuntimeInformation]::OSDescription

        $PowerShell = $PSVersionTable.PSVersion.ToString()

        $LogEntry = @"

========================================
INICIO DE SYSAUDIT
========================================
Fecha: $($script:SysAuditStartTime.ToString("yyyy-MM-dd HH:mm:ss"))
Usuario: $User
Equipo: $Computer
Sistema: $OS
PowerShell: $PowerShell
========================================

"@

        Add-Content `
            -Path $script:SysAuditLogPath `
            -Value $LogEntry `
            -Encoding utf8 `
            -ErrorAction Stop

        Write-Host "[OK] Sistema de registros iniciado." -ForegroundColor Green
    }
    catch {
        Write-Error "SysAudit: No se pudo iniciar el registro: $($_.Exception.Message)"
    }
}


function Write-SysAuditLog {

    param(
        [Parameter(Mandatory)]
        [ValidateSet("INFO", "WARNING", "ERROR", "SUCCESS")]
        [string]$Level,

        [Parameter(Mandatory)]
        [string]$Message
    )

    try {

        $Timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"

        $LogEntry = "[$Timestamp] [$Level] $Message"

        Add-Content `
            -Path $script:SysAuditLogPath `
            -Value $LogEntry `
            -Encoding utf8 `
            -ErrorAction Stop
    }
    catch {
        Write-Warning "SysAudit: No se pudo escribir en el registro: $($_.Exception.Message)"
    }
}


function Complete-SysAuditLog {

    try {

        $EndTime = Get-Date

        if ($null -ne $script:SysAuditStartTime) {

            $Duration = $EndTime - $script:SysAuditStartTime

            Write-SysAuditLog `
                -Level "SUCCESS" `
                -Message "SysAudit finalizado. Duracion: $($Duration.ToString())"
        }

        $LogEntry = @"

========================================
FIN DE SYSAUDIT
Fecha: $($EndTime.ToString("yyyy-MM-dd HH:mm:ss"))
========================================

"@

        Add-Content `
            -Path $script:SysAuditLogPath `
            -Value $LogEntry `
            -Encoding utf8 `
            -ErrorAction Stop
    }
    catch {
        Write-Warning "SysAudit: Error al finalizar el registro: $($_.Exception.Message)"
    }
}

function Show-SysAuditLog {

    Write-Host "`n=== REGISTRO DE ACTIVIDAD ===" -ForegroundColor Cyan

    if (Test-Path $script:SysAuditLogPath) {

        Get-Content `
            -Path $script:SysAuditLogPath `
            -Tail 100
    }
    else {
        Write-Warning "No se encontro el archivo de registro."
    }
}