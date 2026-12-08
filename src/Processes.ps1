
# ==========================================
# SysAudit - Processes
# Informacion de procesos activos
# Version: 1.1.0
# ==========================================

function Get-ProcessInfo {

    try {

        $Processes = Get-Process -ErrorAction Stop |
            Sort-Object CPU -Descending |
            Select-Object -First 20

        $ProcessInfo = foreach ($Process in $Processes) {

            [PSCustomObject]@{
                Nombre  = $Process.ProcessName
                PID     = $Process.Id
                Memoria = [math]::Round($Process.WorkingSet64 / 1MB, 2)
                CPU     = if ($null -ne $Process.CPU) {
                    [math]::Round($Process.CPU, 2)
                }
                else {
                    0
                }
            }
        }

        if (Get-Command Write-SysAuditLog -ErrorAction SilentlyContinue) {
            Write-SysAuditLog `
                -Level SUCCESS `
                -Message "Informacion de procesos obtenida correctamente. Procesos encontrados: $($ProcessInfo.Count)"
        }

        return $ProcessInfo
    }
    catch {

        if (Get-Command Write-SysAuditLog -ErrorAction SilentlyContinue) {
            Write-SysAuditLog `
                -Level ERROR `
                -Message "Error obteniendo informacion de procesos: $_"
        }

        throw
    }
}

function Show-ProcessInfo {

    Write-Host "`n=== PROCESOS ACTIVOS ===" -ForegroundColor Cyan

    $Processes = @(Get-ProcessInfo)

    if ($Processes.Count -gt 0) {

        Write-Host ("{0,-8} {1,-25} {2,12} {3,12}" -f `
            "PID", "Nombre", "Memoria (MB)", "CPU (s)") `
            -ForegroundColor Yellow

        foreach ($Process in $Processes) {

            $Name = $Process.Nombre.Substring(
                0,
                [Math]::Min(25, $Process.Nombre.Length)
            )

            Write-Host ("{0,-8} {1,-25} {2,12:N2} {3,12:N2}" -f `
                $Process.PID,
                $Name,
                $Process.Memoria,
                $Process.CPU
            )
        }
    }
    else {
        Write-Warning "No se encontraron procesos activos."
    }
}