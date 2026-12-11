
# ==========================================
# SysAudit - Storage
# Informacion de almacenamiento
# Version: 1.2.0
# ==========================================

function Get-StorageInfo {

    $StorageInfo = @()

    try {

        if ($IsWindows) {

            $Disks = Get-CimInstance Win32_LogicalDisk `
                -Filter "DriveType = 3" `
                -ErrorAction Stop

            foreach ($Disk in $Disks) {

                if ($Disk.Size -gt 0) {

                    $StorageInfo += [PSCustomObject]@{

                        Dispositivo = $Disk.DeviceID
                        Sistema     = $Disk.FileSystem

                        TotalGB = [math]::Round(
                            $Disk.Size / 1GB, 2
                        )

                        UsadoGB = [math]::Round(
                            ($Disk.Size - $Disk.FreeSpace) / 1GB, 2
                        )

                        LibreGB = [math]::Round(
                            $Disk.FreeSpace / 1GB, 2
                        )

                        Uso = "$([math]::Round(
                            (($Disk.Size - $Disk.FreeSpace) / $Disk.Size) * 100, 2
                        ))%"
                        
                        Montaje = $Disk.DeviceID
                    }
                }
            }
        }
        elseif ($IsLinux) {

            if (-not (Get-Command df -ErrorAction SilentlyContinue)) {
                throw "El comando df no esta disponible."
            }

            $Disks = & df -k -x tmpfs -x devtmpfs `
                --output=source,fstype,size,used,avail,pcent,target

            $ExitCode = $LASTEXITCODE

            if ($ExitCode -ne 0) {

                if (Get-Command Write-SysAuditLog -ErrorAction SilentlyContinue) {

                    Write-SysAuditLog `
                        -Level ERROR `
                        -Message "df fallo. Codigo de salida: $ExitCode"
                }

                throw "Error ejecutando df. Codigo de salida: $ExitCode"
            }

            if (Get-Command Write-SysAuditLog -ErrorAction SilentlyContinue) {

                Write-SysAuditLog `
                    -Level SUCCESS `
                    -Message "df ejecutado correctamente. Codigo de salida: $ExitCode"
            }

            foreach ($Line in ($Disks | Select-Object -Skip 1)) {

                $Parts = $Line.Trim() -split '\s+', 7

                if ($Parts.Count -eq 7) {

                    $StorageInfo += [PSCustomObject]@{

                        Dispositivo = $Parts[0]
                        Sistema     = $Parts[1]

                        TotalGB = [math]::Round(
                            [double]$Parts[2] / 1MB, 2
                        )

                        UsadoGB = [math]::Round(
                            [double]$Parts[3] / 1MB, 2
                        )

                        LibreGB = [math]::Round(
                            [double]$Parts[4] / 1MB, 2
                        )

                        Uso     = $Parts[5]
                        Montaje = $Parts[6]
                    }
                }
            }
        }
        else {
            throw "Sistema operativo no compatible."
        }

        # Registrar resultados obtenidos
        if (Get-Command Write-SysAuditLog -ErrorAction SilentlyContinue) {

            if ($StorageInfo.Count -gt 0) {

                Write-SysAuditLog `
                    -Level INFO `
                    -Message "Informacion de almacenamiento recopilada:"

                foreach ($Disk in $StorageInfo) {

                    Write-SysAuditLog `
                        -Level INFO `
                        -Message "Dispositivo: $($Disk.Dispositivo)"

                    Write-SysAuditLog `
                        -Level INFO `
                        -Message "Sistema de archivos: $($Disk.Sistema)"

                    Write-SysAuditLog `
                        -Level INFO `
                        -Message "Capacidad total: $($Disk.TotalGB) GB"

                    Write-SysAuditLog `
                        -Level INFO `
                        -Message "Espacio utilizado: $($Disk.UsadoGB) GB"

                    Write-SysAuditLog `
                        -Level INFO `
                        -Message "Espacio disponible: $($Disk.LibreGB) GB"

                    Write-SysAuditLog `
                        -Level INFO `
                        -Message "Uso: $($Disk.Uso)"

                    Write-SysAuditLog `
                        -Level INFO `
                        -Message "Punto de montaje: $($Disk.Montaje)"
                }

                Write-SysAuditLog `
                    -Level SUCCESS `
                    -Message "Informacion de almacenamiento recopilada correctamente."
            }
            else {

                Write-SysAuditLog `
                    -Level WARNING `
                    -Message "No se encontraron unidades de almacenamiento."
            }
        }

        return $StorageInfo
    }
    catch {

        if (Get-Command Write-SysAuditLog -ErrorAction SilentlyContinue) {

            Write-SysAuditLog `
                -Level ERROR `
                -Message "Error recopilando informacion de almacenamiento: $($_.Exception.Message)"
        }

        throw
    }
    finally {

        if (Get-Command Write-SysAuditLog -ErrorAction SilentlyContinue) {

            Write-SysAuditLog `
                -Level INFO `
                -Message "Consulta de almacenamiento finalizada."
        }
    }
}

function Show-StorageInfo {

    Write-Host "`n=== INFORMACION DE ALMACENAMIENTO ===" -ForegroundColor Cyan

    $Disks = @(Get-StorageInfo)

    if ($Disks.Count -gt 0) {

        $Disks | Format-Table -AutoSize
    }
    else {

        Write-Warning "No se encontraron unidades de almacenamiento."
    }
}
