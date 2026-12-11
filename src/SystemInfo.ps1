
# ==========================================
# SysAudit - SystemInfo
# Informacion general del sistema
# Version: 1.1.0
# ==========================================

function Get-SystemInfo {

    try {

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

        if (Get-Command Write-SysAuditLog -ErrorAction SilentlyContinue) {

        Write-SysAuditLog -Level INFO -Message "Informacion del sistema recopilada:"

        Write-SysAuditLog -Level INFO -Message "Equipo: $($SystemInfo.Equipo)"
        Write-SysAuditLog -Level INFO -Message "Sistema operativo: $($SystemInfo.Sistema)"
        Write-SysAuditLog -Level INFO -Message "Version del sistema: $($SystemInfo.VersionSO)"
        Write-SysAuditLog -Level INFO -Message "Arquitectura: $($SystemInfo.Arquitectura)"
        Write-SysAuditLog -Level INFO -Message "Procesadores: $($SystemInfo.Procesadores)"
        Write-SysAuditLog -Level INFO -Message "Usuario: $($SystemInfo.Usuario)"
        Write-SysAuditLog -Level INFO -Message "PowerShell: $($SystemInfo.PowerShell)"
        Write-SysAuditLog -Level INFO -Message "Fecha de recopilacion: $($SystemInfo.Fecha.ToString('yyyy-MM-dd HH:mm:ss'))"

        Write-SysAuditLog `
        -Level SUCCESS `
        -Message "Informacion del sistema recopilada correctamente."
        }
        return $SystemInfo
    }
    catch {

        if (Get-Command Write-SysAuditLog -ErrorAction SilentlyContinue) {
            Write-SysAuditLog `
                -Level ERROR `
                -Message "Error recopilando informacion del sistema: $_"
        }

        throw
    }
}

function Show-SystemInfo {

    Write-Host "`n=== INFORMACION DEL SISTEMA ===" -ForegroundColor Cyan

    Get-SystemInfo | Format-List
}
