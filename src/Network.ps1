
# ==========================================
# SysAudit - Network
# Informacion de red
# Version: 1.0.0
# ==========================================

function Get-NetworkInfo {

    Write-Host "`n=== INFORMACION DE RED ===" -ForegroundColor Cyan

    try {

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

            $Addresses = ip -o -4 addr show scope global
            $Routes = ip route show default

            $DNS = Get-Content /etc/resolv.conf -ErrorAction SilentlyContinue |
                Where-Object { $_ -match '^\s*nameserver\s+' } |
                ForEach-Object {
                    ($_ -replace '^\s*nameserver\s+', '').Trim()
                }

            foreach ($Line in $Addresses) {

                if ($Line -match '^\d+:\s+(\S+)\s+inet\s+(\S+)') {

                    $InterfaceName = $Matches[1]
                    $IPAddress = $Matches[2]

                    $Gateway = $Routes |
                        Where-Object { $_ -match "dev\s+$([regex]::Escape($InterfaceName))(\s|$)" } |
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

        if ($NetworkInfo.Count -gt 0) {
            $NetworkInfo | Format-Table -AutoSize
        }
        else {
            Write-Warning "No se encontraron interfaces con IPv4 global."
        }
    }
    catch {
        Write-Error "SysAudit: Error obteniendo informacion de red: $_"
    }
}
