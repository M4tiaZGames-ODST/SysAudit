# ==========================================
# SysAudit - Processes
# Informacion de procesos activos
# ==========================================

function Get-ProcessInfo {

    Write-Host "n=== PROCESOS ACTIVOS ===" -ForegroundColor Cyan

    $Processes = Get-Process | Sort-Object CPU -Descending | Select-Object -First 20

    $ProcessInfo = foreach ($Process in $Processes) {

        [PSCustomObject]@{
            Nombre = $Process.ProcessName
            PID = $Process.Id
            Memoria = [math]::Round($Process.WorkingSet64 / 1MB, 2)
            CPU = if ($null -ne $Process.CPU) {
                [math]::Round($Process.CPU, 2)
            } else {
                0
            }
        }
    }

    $ProcessInfo | Format-Table -AutoSize
}