
# ==========================================
# SysAudit - SystemInfo
# Informacion general del sistema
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

    $SystemInfo = [PSCustomObject]@{
        Equipo         = [Environment]::MachineName
        Sistema        = $OperatingSystem
        VersionSO      = [Environment]::OSVersion.Version
        Arquitectura   = [System.Runtime.InteropServices.RuntimeInformation]::OSArchitecture
        Procesadores   = [Environment]::ProcessorCount
        Usuario        = [Environment]::UserName
        PowerShell     = $PSVersionTable.PSVersion.ToString()
        Fecha          = Get-Date
    }

    Write-Host "`n=== INFORMACION DEL SISTEMA ===" -ForegroundColor Cyan

    $SystemInfo | Format-List
}
