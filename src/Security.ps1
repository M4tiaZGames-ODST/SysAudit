
# ==========================================
# SysAudit - Security
# Comprobaciones basicas de seguridad
# Version: 1.0.0
# ==========================================

function Get-SecurityInfo {

    Write-Host "`n=== AUDITORIA DE SEGURIDAD ===" -ForegroundColor Cyan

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

            $Firewall = systemctl is-active firewalld 2>$null

            $SecurityInfo += [PSCustomObject]@{
                Comprobacion = "Firewall firewalld"
                Resultado = if ($LASTEXITCODE -eq 0) {
                    "Activado"
                } else {
                    "Inactivo"
                }
            }
        }

        # Comprobar SELinux
        if (Get-Command getenforce -ErrorAction SilentlyContinue) {

            $SELinux = getenforce

            $SecurityInfo += [PSCustomObject]@{
                Comprobacion = "SELinux"
                Resultado = $SELinux
            }
        }
    }
    else {
        Write-Warning "Sistema operativo no compatible."
        return
    }

    if ($SecurityInfo.Count -gt 0) {
        $SecurityInfo | Format-Table -AutoSize
    }
    else {
        Write-Warning "No se obtuvieron resultados de seguridad."
    }
}