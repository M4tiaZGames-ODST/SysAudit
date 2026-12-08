
# ==========================================
# SysAudit - Security
# Comprobaciones basicas de seguridad
# Version: 1.1.0
# ==========================================

function Get-SecurityInfo {

    $SecurityInfo = @()

    if ($IsWindows) {

        try {
            $Firewall = Get-NetFirewallProfile -ErrorAction Stop

            foreach ($Profile in $Firewall) {

                $SecurityInfo += [PSCustomObject]@{
                    Comprobacion = "Firewall $($Profile.Name)"
                    Resultado = if ($Profile.Enabled) {
                        "Activado"
                    } else {
                        "Desactivado"
                    }
                }
            }
        }
        catch {
        Write-Warning "No se pudo consultar el firewall."

        if (Get-Command Write-SysAuditLog -ErrorAction SilentlyContinue) {
            Write-SysAuditLog `
            -Level ERROR `
            -Message "Error consultando el firewall de Windows: $_"
    }
}

        try {
            if (Get-Command Get-MpComputerStatus -ErrorAction SilentlyContinue) {

                $Defender = Get-MpComputerStatus -ErrorAction Stop

                $SecurityInfo += [PSCustomObject]@{
                    Comprobacion = "Windows Defender"
                    Resultado = if ($Defender.RealTimeProtectionEnabled) {
                        "Proteccion activada"
                    } else {
                        "Proteccion desactivada"
                    }
                }
            }
        }
        catch {
        Write-Warning "No se pudo consultar Windows Defender."

        if (Get-Command Write-SysAuditLog -ErrorAction SilentlyContinue) {
            Write-SysAuditLog `
            -Level ERROR `
            -Message "Error consultando Windows Defender: $_"
        }
}
    }
    elseif ($IsLinux) {

        # Comprobar firewalld
        if (Get-Command systemctl -ErrorAction SilentlyContinue) {

            $Firewall = & systemctl is-active firewalld 2>$null
$FirewallExitCode = $LASTEXITCODE

if ($FirewallExitCode -eq 0) {

    $FirewallStatus = "Activado"

    if (Get-Command Write-SysAuditLog -ErrorAction SilentlyContinue) {
        Write-SysAuditLog `
            -Level SUCCESS `
            -Message "firewalld esta activo. Codigo de salida: $FirewallExitCode"
    }
}
elseif ($FirewallExitCode -eq 3) {

    $FirewallStatus = "Inactivo"

    if (Get-Command Write-SysAuditLog -ErrorAction SilentlyContinue) {
        Write-SysAuditLog `
            -Level WARNING `
            -Message "firewalld esta inactivo. Codigo de salida: $FirewallExitCode"
    }
}
else {

    $FirewallStatus = "No disponible"

    if (Get-Command Write-SysAuditLog -ErrorAction SilentlyContinue) {
        Write-SysAuditLog `
            -Level ERROR `
            -Message "Error consultando firewalld. Codigo de salida: $FirewallExitCode"
    }
}

$SecurityInfo += [PSCustomObject]@{
    Comprobacion = "Firewall firewalld"
    Resultado = $FirewallStatus
}
        }

        # Comprobar SELinux
        if (Get-Command getenforce -ErrorAction SilentlyContinue) {

            $SELinux = & getenforce 2>$null
$SELinuxExitCode = $LASTEXITCODE

if ($SELinuxExitCode -eq 0) {

    if (Get-Command Write-SysAuditLog -ErrorAction SilentlyContinue) {
        Write-SysAuditLog `
            -Level SUCCESS `
            -Message "SELinux consultado correctamente. Estado: $SELinux. Codigo de salida: $SELinuxExitCode"
    }

    $SecurityInfo += [PSCustomObject]@{
        Comprobacion = "SELinux"
        Resultado = $SELinux
    }
}
else {

    if (Get-Command Write-SysAuditLog -ErrorAction SilentlyContinue) {
        Write-SysAuditLog `
            -Level ERROR `
            -Message "Error consultando SELinux. Codigo de salida: $SELinuxExitCode"
    }

    $SecurityInfo += [PSCustomObject]@{
        Comprobacion = "SELinux"
        Resultado = "No disponible"
    }
}
        }
    }
    else {
        throw "Sistema operativo no compatible."
    }

    return $SecurityInfo
}

function Show-SecurityInfo {

    Write-Host "`n=== AUDITORIA DE SEGURIDAD ===" -ForegroundColor Cyan

    try {

        $Security = @(Get-SecurityInfo)

        if ($Security.Count -gt 0) {
            $Security | Format-Table Comprobacion, Resultado -AutoSize
        }
        else {
            Write-Warning "No se obtuvieron resultados de seguridad."
        }
    }
    catch {
        Write-Error "SysAudit: Error obteniendo informacion de seguridad: $_"
        throw
    }
}