# ==========================================
# SysAudit - Services
# Informacion de servicios del sistema
# Version: 1.0.0
# ==========================================

function Get-ServiceInfo {

    Write-Host "`n=== SERVICIOS DEL SISTEMA ===" -ForegroundColor Cyan

    try {

        $ServiceInfo = @()

        if ($IsWindows) {

            $Services = Get-Service -ErrorAction Stop

            foreach ($Service in $Services) {

                $ServiceInfo += [PSCustomObject]@{
                    Nombre = $Service.DisplayName
                    Estado = $Service.Status
                    Servicio = $Service.Name
                }
            }
        }
        elseif ($IsLinux) {
        if (-not (Get-Command systemctl -ErrorAction SilentlyContinue)) {
                throw "systemctl no esta disponible en este sistema."
            }

            $Services = systemctl list-units `
                --type=service `
                --all `
                --no-pager `
                --plain `
                --no-legend

            foreach ($Line in $Services) {

                $Parts = $Line -split '\s+', 5

                if ($Parts.Count -ge 4) {

                    $ServiceInfo += [PSCustomObject]@{
                        Nombre   = $Parts[0]
                        Estado   = $Parts[2]
                        Servicio = $Parts[3]
                    }
                }
            }
        }
        else {
            throw "Sistema operativo no compatible."
        }

        if ($ServiceInfo.Count -gt 0) {
            $ServiceInfo | Format-Table -AutoSize
        }
        else {
            Write-Warning "No se encontraron servicios."
        }
    }
    catch {
        Write-Error "SysAudit: Error obteniendo servicios: $_"
    }
}