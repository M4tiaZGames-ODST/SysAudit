
# ==========================================
# SysAudit - SystemInfo
# Informacion general del sistema
# Version: 1.1.0
# ==========================================

function Get-SystemInfo {

    $OperatingSystem = if ($IsWindows) {
        "Windows"
    }
    elseif ($IsLinux) {
        "Linux"
    }
    elseif ($IsMacOS) {
        "macOS"
    }
    else {
        "Desconocido"
    }

    # Identificar al usuario actual
    $CurrentUser = if ($env:USERNAME) {
        $env:USERNAME
    }
    elseif ($env:USER) {
        $env:USER
    }
    else {
        [Environment]::UserName
    }

    # Recopilar informacion
    $SystemInfo = [PSCustomObject]@{

        Equipo       = [Environment]::MachineName
        Sistema      = $OperatingSystem
        VersionSO    = [Environment]::OSVersion.Version.ToString()
        Arquitectura = [System.Runtime.InteropServices.RuntimeInformation]::OSArchitecture.ToString()
        Procesadores = [Environment]::ProcessorCount
        Usuario      = $CurrentUser
        PowerShell   = $PSVersionTable.PSVersion.ToString()
        Fecha        = Get-Date
    }

    # Devolver el objeto
    return $SystemInfo
}

function Show-SystemInfo {

    Write-Host "`n=== INFORMACION DEL SISTEMA ===" -ForegroundColor Cyan

    Get-SystemInfo | Format-List
}
