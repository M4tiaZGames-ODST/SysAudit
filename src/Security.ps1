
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
        }
    }
    elseif ($IsLinux) {

        # Comprobar firewalld
        if (Get-Command systemctl -ErrorAction SilentlyContinue) {

            $Firewall = & systemctl is-active firewalld 2>$null
            $FirewallExitCode = $LASTEXITCODE

            $SecurityInfo += [PSCustomObject]@{
                Comprobacion = "Firewall firewalld"
                Resultado = if ($FirewallExitCode -eq 0) {
                    "Activado"
                } else {
                    "Inactivo"
                }
            }
        }

        # Comprobar SELinux
        if (Get-Command getenforce -ErrorAction SilentlyContinue) {

            $SELinux = & getenforce 2>$null
            $SELinuxExitCode = $LASTEXITCODE

            if ($SELinuxExitCode -eq 0) {
                $SecurityInfo += [PSCustomObject]@{
                    Comprobacion = "SELinux"
                    Resultado = $SELinux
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
    }
}
