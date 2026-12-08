
# ==========================================
# SysAudit - Network
# Informacion de red
# Version: 1.1.0
# ==========================================

function Get-NetworkInfo {

    $NetworkInfo = @()

    if ($IsWindows) {

        $Interfaces = Get-NetIPConfiguration -ErrorAction Stop

        foreach ($Interface in $Interfaces) {

            $IPv4 = $Interface.IPv4Address.IPAddress -join ", "
            $Gateway = $Interface.IPv4DefaultGateway.NextHop -join ", "
            $DNS = $Interface.DnsServer.ServerAddresses -join ", "

            $NetworkInfo += [PSCustomObject]@{
                Interfaz = $Interface.InterfaceAlias
                IPv4     = if ($IPv4) { $IPv4 } else { "Sin direccion" }
                Gateway  = if ($Gateway) { $Gateway } else { "No disponible" }
                DNS      = if ($DNS) { $DNS } else { "No disponible" }
            }
        }
    }
    elseif ($IsLinux) {

        if (-not (Get-Command ip -ErrorAction SilentlyContinue)) {
            throw "El comando ip no esta disponible."
        }

        $Addresses = & ip -o -4 addr show scope global
        $AddressExitCode = $LASTEXITCODE

        if ($AddressExitCode -ne 0) {

        if (Get-Command Write-SysAuditLog -ErrorAction SilentlyContinue) {
            Write-SysAuditLog `
            -Level ERROR `
            -Message "ip addr fallo. Codigo de salida: $AddressExitCode"
        }

        throw "Error obteniendo direcciones IP. Codigo: $AddressExitCode"
        }

        if (Get-Command Write-SysAuditLog -ErrorAction SilentlyContinue) {
        Write-SysAuditLog `
            -Level SUCCESS `
            -Message "ip addr ejecutado correctamente. Codigo de salida: $AddressExitCode"
        }

        $Routes = & ip route show default
$RouteExitCode = $LASTEXITCODE

if ($RouteExitCode -ne 0) {

    if (Get-Command Write-SysAuditLog -ErrorAction SilentlyContinue) {
        Write-SysAuditLog `
            -Level ERROR `
            -Message "ip route fallo. Codigo de salida: $RouteExitCode"
    }

    throw "Error obteniendo rutas de red. Codigo: $RouteExitCode"
}

if (Get-Command Write-SysAuditLog -ErrorAction SilentlyContinue) {
    Write-SysAuditLog `
        -Level SUCCESS `
        -Message "ip route ejecutado correctamente. Codigo de salida: $RouteExitCode"
}

       try {
    $DNS = Get-Content /etc/resolv.conf -ErrorAction Stop |
        Where-Object { $_ -match '^\s*nameserver\s+' } |
        ForEach-Object {
            ($_ -replace '^\s*nameserver\s+', '').Trim()
        }

    if (Get-Command Write-SysAuditLog -ErrorAction SilentlyContinue) {
        Write-SysAuditLog `
            -Level SUCCESS `
            -Message "Servidores DNS obtenidos correctamente."
    }
}
catch {
    if (Get-Command Write-SysAuditLog -ErrorAction SilentlyContinue) {
        Write-SysAuditLog `
            -Level ERROR `
            -Message "Error obteniendo servidores DNS: $_"
    }

    throw
}

        foreach ($Line in $Addresses) {

            if ($Line -match '^\d+:\s+(\S+)\s+inet\s+(\S+)') {

                $InterfaceName = $Matches[1]
                $IPAddress = $Matches[2]

                $Gateway = $Routes |
                    Where-Object {
                        $_ -match "dev\s+$([regex]::Escape($InterfaceName))(\s|$)"
                    } |
                    ForEach-Object {
                        if ($_ -match 'default via (\S+)') {
                            $Matches[1]
                        }
                    }

                $NetworkInfo += [PSCustomObject]@{
                    Interfaz = $InterfaceName
                    IPv4     = $IPAddress
                    Gateway  = if ($Gateway) {
                        $Gateway -join ", "
                    } else {
                        "No disponible"
                    }
                    DNS      = if ($DNS) {
                        $DNS -join ", "
                    } else {
                        "No disponible"
                    }
                }
            }
        }
    }
    else {
        throw "Sistema operativo no compatible."
    }

    return $NetworkInfo
}

function Show-NetworkInfo {

    Write-Host "`n=== INFORMACION DE RED ===" -ForegroundColor Cyan

    try {
        $Network = @(Get-NetworkInfo)

        if ($Network.Count -gt 0) {
            $Network | Format-Table Interfaz, IPv4, Gateway, DNS -AutoSize
        }
        else {
            Write-Warning "No se encontraron interfaces con IPv4 global."
        }
    }
    catch {
        Write-Error "SysAudit: Error obteniendo informacion de red: $_"
        throw
    }
}
