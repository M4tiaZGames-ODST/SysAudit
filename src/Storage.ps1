
# ==========================================
# SysAudit - Storage
# Informacion de almacenamiento
# ==========================================

function Get-StorageInfo {

    Write-Host "`n=== INFORMACION DE ALMACENAMIENTO ===" -ForegroundColor Cyan

    if ($IsWindows) {

        $Disks = Get-CimInstance Win32_LogicalDisk -Filter "DriveType = 3"

        foreach ($Disk in $Disks) {

            [PSCustomObject]@{
                Unidad       = $Disk.DeviceID
                Sistema      = $Disk.FileSystem
                TotalGB      = [math]::Round($Disk.Size / 1GB, 2)
                UsadoGB      = [math]::Round(($Disk.Size - $Disk.FreeSpace) / 1GB, 2)
                LibreGB      = [math]::Round($Disk.FreeSpace / 1GB, 2)
                UsoPorcentaje = [math]::Round((($Disk.Size - $Disk.FreeSpace) / $Disk.Size) * 100, 2)
            }
        }
    }
    elseif ($IsLinux) {

        $Disks = df -k -x tmpfs -x devtmpfs --output=source,fstype,size,used,avail,pcent,target

        foreach ($Line in ($Disks | Select-Object -Skip 1)) {

            $Parts = $Line -split '\s+', 7

            if ($Parts.Count -eq 7) {

                [PSCustomObject]@{
                    Dispositivo = $Parts[0]
                    Sistema     = $Parts[1]
                    TotalGB     = [math]::Round([double]$Parts[2] / 1MB, 2)
                    UsadoGB     = [math]::Round([double]$Parts[3] / 1MB, 2)
                    LibreGB     = [math]::Round([double]$Parts[4] / 1MB, 2)
                    Uso         = $Parts[5]
                    Montaje     = $Parts[6]
                }
            }
        }
    }
    else {
        Write-Warning "Sistema operativo no compatible."
    }
}
