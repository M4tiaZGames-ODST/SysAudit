
# ==========================================
# SysAudit - Reports
# Generacion de informes
# Version: 1.1.0
# ==========================================

function New-SysAuditReport {

    Write-Host "`n=== GENERACION DE INFORMES ===" -ForegroundColor Cyan

    Write-Host ""
    Write-Host "1. Generar informe TXT"
    Write-Host "2. Generar informe HTML"
    Write-Host "3. Generar informe JSON"
    Write-Host "0. Cancelar"

    $Format = Read-Host "`nSeleccione el formato"

    if ($Format -eq "0") {
        return
    }

    if ($Format -notin @("1", "2", "3")) {
        Write-Warning "Formato no valido."
        return
    }

    # Directorio de informes
    $ProjectRoot = Split-Path -Parent $PSScriptRoot
    $ReportsPath = Join-Path $ProjectRoot "reports"

    if (-not (Test-Path $ReportsPath)) {
        New-Item -Path $ReportsPath -ItemType Directory -Force |
            Out-Null
    }

    # Metadata
    $Date = Get-Date
    $Computer = [Environment]::MachineName
    $User = if ($env:USERNAME) {
        $env:USERNAME
    }
    elseif ($env:USER) {
        $env:USER
    }
    else {
        [Environment]::UserName
    }

    $OS = [System.Runtime.InteropServices.RuntimeInformation]::OSDescription
    $FileDate = $Date.ToString("yyyy-MM-dd_HH-mm-ss")

    $Extension = switch ($Format) {
        "1" { "txt" }
        "2" { "html" }
        "3" { "json" }
    }

    $FileName = "SysAudit_$FileDate.$Extension"
    $FilePath = Join-Path $ReportsPath $FileName

    # Modulos de auditoria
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
            $Result = @(& $Action)

            $Sections += [PSCustomObject]@{
                Name = $Module.Name
                Status = "Completado"
                Data = $Result
                Error = $null
            }
        }
        catch {

            $Sections += [PSCustomObject]@{
                Name = $Module.Name
                Status = "Fallido"
                Data = @()
                Error = $_.Exception.Message
            }

            Write-Warning "Error en $($Module.Name): $($_.Exception.Message)"
        }
    }

    # Objeto principal del informe
    $ReportData = [PSCustomObject]@{
        Proyecto = "SysAudit"
        Tipo = "Informe de diagnostico"
        Equipo = $Computer
        Usuario = $User
        Sistema = $OS
        PowerShell = $PSVersionTable.PSVersion.ToString()
        Fecha = $Date.ToString("yyyy-MM-dd")
        Hora = $Date.ToString("HH:mm:ss")
        Secciones = $Sections
    }

    # Generar TXT
    if ($Format -eq "1") {

        $Report = @"
SYSAUDIT
INFORME DE DIAGNOSTICO
========================================

Equipo: $Computer
Usuario: $User
Sistema: $OS
PowerShell: $($PSVersionTable.PSVersion)
Fecha: $($Date.ToString("dd/MM/yyyy HH:mm:ss"))

========================================
RESULTADOS DE LA AUDITORIA
========================================

"@

        foreach ($Section in $Sections) {

            $Report += "`n`n=== $($Section.Name) ===`n"
            $Report += "Estado: $($Section.Status)`n"

            if ($Section.Status -eq "Completado") {
                $Content = ConvertTo-Json `
                    -InputObject $Section.Data `
                    -Depth 10

                $Report += $Content
            }
            else {
                $Report += "Error: $($Section.Error)"
            }
        }

        Set-Content -Path $FilePath -Value $Report -Encoding utf8
    }

    # Generar HTML
    elseif ($Format -eq "2") {

        $HtmlSections = foreach ($Section in $Sections) {

            $SafeName = [System.Net.WebUtility]::HtmlEncode($Section.Name)
            $SafeStatus = [System.Net.WebUtility]::HtmlEncode($Section.Status)

            if ($Section.Status -eq "Completado") {
                $Content = ConvertTo-Json `
                    -InputObject $Section.Data `
                    -Depth 10
            }
            else {
                $Content = "Error: $($Section.Error)"
            }

            $SafeContent = [System.Net.WebUtility]::HtmlEncode($Content)

            @"
<section>
    <h2>$SafeName</h2>
    <p>Estado: $SafeStatus</p>
    <pre>$SafeContent</pre>
</section>
"@
        }

        $SafeComputer = [System.Net.WebUtility]::HtmlEncode($Computer)
        $SafeUser = [System.Net.WebUtility]::HtmlEncode($User)
        $SafeOS = [System.Net.WebUtility]::HtmlEncode($OS)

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
        <p>Usuario: $SafeUser</p>
        <p>Sistema: $SafeOS</p>
        <p>Fecha: $($Date.ToString("dd/MM/yyyy HH:mm:ss"))</p>
    </header>

    $($HtmlSections -join "`n")

</body>
</html>
"@

        Set-Content -Path $FilePath -Value $HTML -Encoding utf8
    }

    # Generar JSON
    elseif ($Format -eq "3") {

        $JSON = ConvertTo-Json -InputObject $ReportData -Depth 10

        Set-Content -Path $FilePath -Value $JSON -Encoding utf8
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
            $_.Extension -in @(".txt", ".html", ".json")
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
        Format-Table Numero, Archivo, Formato, Fecha -AutoSize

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

        Write-Host "`nEl informe $($SelectedReport.Formato) esta guardado en:" -ForegroundColor Green
        Write-Host $SelectedReport.Ruta
        Write-Host "Puedes abrirlo con una aplicacion compatible."
    }
}