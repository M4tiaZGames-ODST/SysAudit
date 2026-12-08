
# ==========================================
# SysAudit - Storage
# Informacion de almacenamiento
# Version: 1.1.0
# ==========================================

function Get-StorageInfo {

    $StorageInfo = @()

    if ($IsWindows) {

        $Disks = Get-CimInstance Win32_LogicalDisk `
            -Filter "DriveType = 3" `
            -ErrorAction Stop

        foreach ($Disk in $Disks) {

            if ($Disk.Size -gt 0) {

                $StorageInfo += [PSCustomObject]@{
                    Unidad         = $Disk.DeviceID
                    Sistema        = $Disk.FileSystem
                    TotalGB        = [math]::Round($Disk.Size / 1GB, 2)
                    UsadoGB        = [math]::Round(
                        ($Disk.Size - $Disk.FreeSpace) / 1GB, 2
                    )
                    LibreGB        = [math]::Round($Disk.FreeSpace / 1GB, 2)
                    UsoPorcentaje  = [math]::Round(
                        (($Disk.Size - $Disk.FreeSpace) / $Disk.Size) * 100, 2
                    )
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

            $Parts = $Line -split '\s+', 7

            if ($Parts.Count -eq 7) {

                $StorageInfo += [PSCustomObject]@{
                    Dispositivo = $Parts[0]
                    Sistema     = $Parts[1]
                    TotalGB     = [math]::Round(
                        [double]$Parts[2] / 1MB, 2
                    )
                    UsadoGB     = [math]::Round(
                        [double]$Parts[3] / 1MB, 2
                    )
                    LibreGB     = [math]::Round(
                        [double]$Parts[4] / 1MB, 2
                    )
                    Uso         = $Parts[5]
                    Montaje     = $Parts[6]
                }
            }
        }
    }
    else {
        throw "Sistema operativo no compatible."
    }

    return $StorageInfo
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
