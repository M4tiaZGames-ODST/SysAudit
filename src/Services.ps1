
# ==========================================
# SysAudit - Services
# Informacion de servicios del sistema
# Version: 1.1.0
# ==========================================

function Get-ServiceInfo {

    $ServiceInfo = @()

    if ($IsWindows) {

        $Services = Get-Service -ErrorAction Stop

        foreach ($Service in $Services) {

            $ServiceInfo += [PSCustomObject]@{
                Nombre   = $Service.DisplayName
                Estado   = $Service.Status
                Servicio = $Service.Name
            }
        }
    }
    elseif ($IsLinux) {

        if (-not (Get-Command systemctl -ErrorAction SilentlyContinue)) {
            throw "systemctl no esta disponible en este sistema."
        }

        $Services = & systemctl list-units `
            --type=service `
            --all `
            --no-pager `
            --plain `
            --no-legend

       $ExitCode = $LASTEXITCODE

        if ($ExitCode -ne 0) {

        if (Get-Command Write-SysAuditLog -ErrorAction SilentlyContinue) {
        Write-SysAuditLog `
            -Level ERROR `
            -Message "systemctl list-units fallo. Codigo de salida: $ExitCode"
        }   

        throw "Error ejecutando systemctl. Codigo de salida: $ExitCode"
        }

        if (Get-Command Write-SysAuditLog -ErrorAction SilentlyContinue) {
            Write-SysAuditLog `
            -Level SUCCESS `
            -Message "systemctl list-units ejecutado correctamente. Codigo de salida: $ExitCode"
        }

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

    return $ServiceInfo
}


function Show-ServiceInfo {

    Write-Host "`n=== SERVICIOS DEL SISTEMA ===" -ForegroundColor Cyan

    try {

        $Services = @(Get-ServiceInfo)

        if ($Services.Count -gt 0) {

            Write-Host ("{0,-45} {1,-12} {2,-12}" -f `
                "Nombre", "Estado", "Servicio") `
                -ForegroundColor Yellow

            foreach ($Service in $Services) {

                $Name = $Service.Nombre.Substring(
                    0,
                    [Math]::Min(45, $Service.Nombre.Length)
                )

                Write-Host ("{0,-45} {1,-12} {2,-12}" -f `
                    $Name,
                    $Service.Estado,
                    $Service.Servicio
                )
            }
        }
        else {
            Write-Warning "No se encontraron servicios."
        }
    }
    catch {
        Write-Error "SysAudit: Error obteniendo servicios: $_"
    }
}

