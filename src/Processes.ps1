
# ==========================================
# SysAudit - Network
# Informacion de red
# Version: 1.2.0
# ==========================================

function Get-NetworkInfo {

    $NetworkInfo = @()

    try {

        if ($IsWindows) {

            $Interfaces = Get-NetIPConfiguration -ErrorAction Stop

            foreach ($Interface in $Interfaces) {

                $IPv4 = $Interface.IPv4Address.IPAddress -join ", "
                $Gateway = $Interface.IPv4DefaultGateway.NextHop -join ", "
                $DNS = $Interface.DnsServer.ServerAddresses -join ", "

                $MacAddress = if ($Interface.NetAdapter) {
                    $Interface.NetAdapter.MacAddress
                }
                else {
                    "No disponible"
                }

                $NetworkInfo += [PSCustomObject]@{

                    Interfaz = $Interface.InterfaceAlias
                    IPv4     = if ($IPv4) { $IPv4 } else { "Sin direccion" }
                    MAC      = if ($MacAddress) { $MacAddress } else { "No disponible" }
                    Gateway  = if ($Gateway) { $Gateway } else { "No disponible" }
                    DNS      = if ($DNS) { $DNS } else { "No disponible" }
                }
            }
        }
        elseif ($IsLinux) {

            if (-not (Get-Command ip -ErrorAction SilentlyContinue)) {
                throw "El comando ip no esta disponible."
            }

            # Obtener direcciones IPv4
            $Addresses = & ip -o -4 addr show scope global
            $AddressExitCode = $LASTEXITCODE

            if ($AddressExitCode -ne 0) {

                Write-SysAuditLog `
                    -Level ERROR `
                    -Message "ip addr fallo. Codigo de salida: $AddressExitCode"

                throw "Error obteniendo direcciones IP. Codigo: $AddressExitCode"
            }

            Write-SysAuditLog `
                -Level SUCCESS `
                -Message "ip addr ejecutado correctamente. Codigo de salida: $AddressExitCode"

            # Obtener direcciones MAC
            $Links = & ip -o link show
            $LinkExitCode = $LASTEXITCODE

            if ($LinkExitCode -ne 0) {

                Write-SysAuditLog `
                    -Level ERROR `
                    -Message "ip link fallo. Codigo de salida: $LinkExitCode"

                throw "Error obteniendo interfaces de red. Codigo: $LinkExitCode"
            }

            Write-SysAuditLog `
                -Level SUCCESS `
                -Message "ip link ejecutado correctamente. Codigo de salida: $LinkExitCode"

            # Obtener rutas predeterminadas
            $Routes = & ip route show default
            $RouteExitCode = $LASTEXITCODE

            if ($RouteExitCode -ne 0) {

                Write-SysAuditLog `
                    -Level ERROR `
                    -Message "ip route fallo. Codigo de salida: $RouteExitCode"

                throw "Error obteniendo rutas de red. Codigo: $RouteExitCode"
            }

            Write-SysAuditLog `
                -Level SUCCESS `
                -Message "ip route ejecutado correctamente. Codigo de salida: $RouteExitCode"

            # Obtener servidores DNS
            try {

                $DNS = Get-Content /etc/resolv.conf -ErrorAction Stop |
                    Where-Object { $_ -match '^\s*nameserver\s+' } |
                    ForEach-Object {
                        ($_ -replace '^\s*nameserver\s+', '').Trim()
                    }

                Write-SysAuditLog `
                    -Level SUCCESS `
                    -Message "Servidores DNS obtenidos correctamente."
            }
            catch {

                Write-SysAuditLog `
                    -Level ERROR `
                    -Message "Error obteniendo servidores DNS: $($_.Exception.Message)"

                throw
            }

            # Procesar interfaces IPv4
            foreach ($Line in $Addresses) {

                if ($Line -match '^\d+:\s+(\S+)\s+inet\s+(\S+)') {

                    $InterfaceName = $Matches[1]
                    $IPAddress = $Matches[2]

                    # Buscar direccion MAC
                    $MacAddress = $Links |
                        Where-Object {
                            $_ -match "^\d+:\s+$([regex]::Escape($InterfaceName)):"
                        } |
                        ForEach-Object {
                            if ($_ -match 'link/ether\s+(\S+)') {
                                $Matches[1]
                            }
                        }

                    # Buscar puerta de enlace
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
                        MAC      = if ($MacAddress) {
                            $MacAddress -join ", "
                        }
                        else {
                            "No disponible"
                        }
                        Gateway = if ($Gateway) {
                            $Gateway -join ", "
                        }
                        else {
                            "No disponible"
                        }
                        DNS = if ($DNS) {
                            $DNS -join ", "
                        }
                        else {
                            "No disponible"
                        }
                    }
                }
            }
        }
        else {

            throw "Sistema operativo no compatible."
        }

        # Registrar resultados
        if ($NetworkInfo.Count -gt 0) {

            Write-SysAuditLog `
                -Level INFO `
                -Message "Informacion de red recopilada:"

            foreach ($Interface in $NetworkInfo) {

                Write-SysAuditLog `
                    -Level INFO `
                    -Message "Interfaz: $($Interface.Interfaz)"

                Write-SysAuditLog `
                    -Level INFO `
                    -Message "IPv4: $($Interface.IPv4)"

                Write-SysAuditLog `
                    -Level INFO `
                    -Message "MAC: $($Interface.MAC)"

                Write-SysAuditLog `
                    -Level INFO `
                    -Message "Puerta de enlace: $($Interface.Gateway)"

                Write-SysAuditLog `
                    -Level INFO `
                    -Message "Servidores DNS: $($Interface.DNS)"
            }

            Write-SysAuditLog `
                -Level SUCCESS `
                -Message "Informacion de red recopilada correctamente."
        }
        else {

            Write-SysAuditLog `
                -Level WARNING `
                -Message "No se encontraron interfaces con IPv4 global."
        }

        return $NetworkInfo
    }
    catch {

        Write-SysAuditLog `
            -Level ERROR `
            -Message "Error recopilando informacion de red: $($_.Exception.Message)"

        throw
    }
    finally {

        Write-SysAuditLog `
            -Level INFO `
            -Message "Consulta de red finalizada."
    }
}

function Show-NetworkInfo {

    Write-Host "`n=== INFORMACION DE RED ===" -ForegroundColor Cyan

    try {

        $Network = @(Get-NetworkInfo)

        if ($Network.Count -gt 0) {

            $Network |
                Format-Table Interfaz, IPv4, MAC, Gateway, DNS -AutoSize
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
