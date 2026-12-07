
# ==========================================
# SysAudit - Reports
# Generacion de informes
# Version: 1.0.0
# ==========================================

function New-SysAuditReport {

    Write-Host "`n=== GENERACION DE INFORMES ===" -ForegroundColor Cyan

    Write-Host ""
    Write-Host "1. Generar informe TXT"
    Write-Host "2. Generar informe HTML"
    Write-Host "0. Cancelar"

    $Format = Read-Host "`nSeleccione el formato"

    if ($Format -eq "0") {
        return
    }

    if ($Format -notin @("1", "2")) {
        Write-Warning "Formato no valido."
        return
    }

    # Crear directorio de informes
    $ProjectRoot = Split-Path -Parent $PSScriptRoot
    $ReportsPath = Join-Path $ProjectRoot "reports"

    if (-not (Test-Path $ReportsPath)) {
        New-Item -Path $ReportsPath -ItemType Directory -Force |
            Out-Null
    }

    # Informacion general
    $Date = Get-Date
    $Computer = [Environment]::MachineName

    $FileDate = $Date.ToString("yyyy-MM-dd_HH-mm-ss")

    $Extension = if ($Format -eq "1") {
        "txt"
    } else {
        "html"
    }

    $FileName = "SysAudit_$FileDate.$Extension"
    $FilePath = Join-Path $ReportsPath $FileName

    # Modulos que se ejecutaran
    $Modules = @(
        @{
            Name = "Informacion del sistema"
            Action = { Get-SystemInfo }
        },
        @{
            Name = "Almacenamiento"
            Action = { Get-StorageInfo }
        },
        @{
            Name = "Procesos"
            Action = { Get-ProcessInfo }
        },
        @{
            Name = "Red"
            Action = { Get-NetworkInfo }
        },
        @{
            Name = "Servicios"
            Action = { Get-ServiceInfo }
        },
        @{
            Name = "Seguridad"
            Action = { Get-SecurityInfo }
        }
    )

    $Sections = @()

    Write-Host "`nEjecutando diagnosticos..." -ForegroundColor Yellow

    foreach ($Module in $Modules) {

        Write-Host "Procesando: $($Module.Name)"

        try {

            $Action = $Module.Action

            $Result = & $Action *>&1 | Out-String -Width 200

            if ([string]::IsNullOrWhiteSpace($Result)) {
                $Result = "No se obtuvieron resultados."
            }
        }
        catch {
            $Result = "Error ejecutando modulo: $($_.Exception.Message)"
        }

        $Sections += [PSCustomObject]@{
            Name = $Module.Name
            Content = $Result.Trim()
        }
    }

    # Encabezado del informe
    $Header = @"
SYSAUDIT
INFORME DE DIAGNOSTICO
========================================

Equipo: $Computer
Fecha: $($Date.ToString("dd/MM/yyyy"))
Hora: $($Date.ToString("HH:mm:ss"))
Sistema: $([System.Runtime.InteropServices.RuntimeInformation]::OSDescription)
PowerShell: $($PSVersionTable.PSVersion)

========================================
RESULTADOS DE LA AUDITORIA
========================================

"@

    if ($Format -eq "1") {

        # Generar informe TXT
        $Report = $Header

        foreach ($Section in $Sections) {

            $Report += "`n`n=== $($Section.Name) ===`n"
            $Report += $Section.Content
        }

        Set-Content -Path $FilePath -Value $Report -Encoding utf8
    }
    else {

        # Generar informe HTML
        $HtmlSections = foreach ($Section in $Sections) {

            $SafeName = [System.Net.WebUtility]::HtmlEncode($Section.Name)
            $SafeContent = [System.Net.WebUtility]::HtmlEncode($Section.Content)

            @"
<section>
    <h2>$SafeName</h2>
    <pre>$SafeContent</pre>
</section>
"@
        }

        $SafeComputer = [System.Net.WebUtility]::HtmlEncode($Computer)
        $SafeOS = [System.Net.WebUtility]::HtmlEncode(
            [System.Runtime.InteropServices.RuntimeInformation]::OSDescription
        )

        $HTML = @"
<!DOCTYPE html>
<html lang="es">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>SysAudit - Informe</title>
    <style>
        body {
            font-family: Arial, sans-serif;
            background: #f4f4f4;
            color: #222;
            margin: 40px;
        }

        header {
            background: #202b3c;
            color: white;
            padding: 25px;
            border-radius: 8px;
        }

        section {
            background: white;
            padding: 20px;
            margin-top: 20px;
            border-radius: 8px;
        }

        pre {
            white-space: pre-wrap;
            overflow-wrap: anywhere;
            font-family: Consolas, monospace;
        }

        h2 {
            color: #245b91;
        }
    </style>
</head>
<body>
    <header>
        <h1>SysAudit</h1>
        <h2>Informe de diagnostico</h2>
        <p>Equipo: $SafeComputer</p>
        <p>Sistema: $SafeOS</p>
        <p>Fecha: $($Date.ToString("dd/MM/yyyy HH:mm:ss"))</p>
    </header>

    $($HtmlSections -join "`n")

</body>
</html>
"@

        Set-Content -Path $FilePath -Value $HTML -Encoding utf8
    }

    Write-Host "`nInforme generado correctamente." -ForegroundColor Green
    Write-Host "Archivo: $FilePath"
}

# ==========================================
# SysAudit - Audit History
# Historial de auditorias
# ==========================================

function Show-AuditHistory {

    Write-Host "`n=== HISTORIAL DE AUDITORIAS ===" -ForegroundColor Cyan

    $ProjectRoot = Split-Path -Parent $PSScriptRoot
    $ReportsPath = Join-Path $ProjectRoot "reports"

    if (-not (Test-Path $ReportsPath)) {
        Write-Warning "No existe el directorio de informes."
        return
    }

    $Reports = Get-ChildItem -Path $ReportsPath -File |
        Where-Object {
            $_.Extension -in @(".txt", ".html")
        } |
        Sort-Object LastWriteTime -Descending

    if (-not $Reports) {
        Write-Host "Todavia no existen auditorias registradas."
        return
    }

    $Index = 1

    $ReportList = foreach ($Report in $Reports) {

        [PSCustomObject]@{
            Numero = $Index
            Archivo = $Report.Name
            Formato = $Report.Extension.TrimStart(".").ToUpper()
            Fecha = $Report.LastWriteTime
            Ruta = $Report.FullName
        }

        $Index++
    }

    $ReportList |
        Select-Object Numero, Archivo, Formato, Fecha |
        Format-Table -AutoSize

    Write-Host ""
    Write-Host "0. Volver"

    $Selection = Read-Host "Seleccione un informe para consultar"

    if ($Selection -eq "0") {
        return
    }

    $SelectedReport = $ReportList |
        Where-Object { $_.Numero -eq $Selection }

    if (-not $SelectedReport) {
        Write-Warning "Seleccion no valida."
        return
    }

    if ($SelectedReport.Formato -eq "TXT") {

        Write-Host "`n=== CONTENIDO DEL INFORME ===" -ForegroundColor Cyan

        Get-Content -Path $SelectedReport.Ruta

    }
    else {

        Write-Host "`nEl informe HTML esta guardado en:" -ForegroundColor Green
        Write-Host $SelectedReport.Ruta
        Write-Host "Puedes abrirlo con tu navegador."
    }
}
