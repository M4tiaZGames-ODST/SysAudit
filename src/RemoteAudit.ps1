# ==========================================
# SysAudit - RemoteAudit
# Administracion de equipos remotos
# Version: 1.0.0
# ==========================================

function Get-RemoteInventory {

    $ProjectRoot = Split-Path -Parent $PSScriptRoot
    $InventoryPath = Join-Path $ProjectRoot "inventory/equipos.json"

    if (-not (Test-Path $InventoryPath)) {
        throw "No se encontro el inventario de equipos."
    }

    try {
        $Inventory = Get-Content $InventoryPath -Raw | ConvertFrom-Json -ErrorAction Stop

        return $Inventory.Equipos
    }
    catch {
        throw "Error leyendo el inventario: $($_.Exception.Message)"
    }
}

function Get-RemoteReports {

    $ProjectRoot = Split-Path -Parent $PSScriptRoot
    $ReportsPath = Join-Path $ProjectRoot "inventory/informes.json"

    if (-not (Test-Path $ReportsPath)) {
        throw "No se encontro el catalogo de informes."
    }

    try {
        $Catalog = Get-Content $ReportsPath -Raw |
            ConvertFrom-Json -ErrorAction Stop

        return $Catalog.Informes
    }
    catch {
        throw "Error leyendo el catalogo: $($_.Exception.Message)"
    }
}

function Show-RemoteInventory {

    Write-Host "`n=== INVENTARIO DE EQUIPOS REMOTOS ===" -ForegroundColor Cyan

    try {
        $Equipos = @(Get-RemoteInventory)

        if ($Equipos.Count -eq 0) {
            Write-Warning "No hay equipos registrados."
            return
        }

        $Equipos | Select-Object ID, Nombre, Sistema, DireccionIP, Protocolo | Format-Table -AutoSize
    }
    catch {
        Write-Error $_
    }
}

function Show-RemoteReports {

    Write-Host "`n=== INFORMES DISPONIBLES ===" -ForegroundColor Cyan

    try {
        $Reports = @(Get-RemoteReports)

        if ($Reports.Count -eq 0) {
            Write-Warning "No hay informes registrados."
            return
        }

        $Reports |
            Select-Object ID, Nombre, Modulo, Funcion |
            Format-Table -AutoSize
    }
    catch {
        Write-Error $_
    }
}

function Select-RemoteComputer {

    Write-Host "`n=== SELECCIONAR EQUIPO ===" -ForegroundColor Cyan

    try {
        $Equipos = @(Get-RemoteInventory)

        if ($Equipos.Count -eq 0) {
            Write-Warning "No hay equipos disponibles."
            return
        }

        $Equipos |
            Select-Object ID, Nombre, Sistema |
            Format-Table -AutoSize

        $Selection = Read-Host "Ingrese el ID del equipo (0 para volver)"

        if ($Selection -eq "0") {
            return
        }

        if ($Selection -notmatch '^\d+$') {
            Write-Warning "Debe ingresar un ID numerico."
            return
        }

        $ID = [int]$Selection

        $Equipo = $Equipos |
            Where-Object { [int]$_.ID -eq $ID } |
            Select-Object -First 1

        if (-not $Equipo) {
            Write-Warning "Equipo no encontrado."
            return
        }

        Write-Host "`nEquipo seleccionado:" -ForegroundColor Green
        $Equipo | Format-List

        return $Equipo
    }
    catch {
        Write-Error "Error seleccionando equipo: $($_.Exception.Message)"
    }
}


function Select-RemoteReports {

    Write-Host "`n=== SELECCIONAR INFORMES ===" -ForegroundColor Cyan

    $Reports = @(Get-RemoteReports)

    if ($Reports.Count -eq 0) {
        Write-Warning "No hay informes disponibles."
        return
    }

    # Mostrar el catalogo sin contaminar el resultado de la funcion
    $Reports |
        Select-Object ID, Nombre, Modulo |
        Format-Table -AutoSize |
        Out-Host

    $Selection = Read-Host "Ingrese los ID separados por comas (0 para volver)"

    if ($Selection -eq "0") {
        return
    }

    $IDs = @(
        $Selection -split ',' |
        ForEach-Object { $_.Trim() }
    )

    if ($IDs.Count -eq 0 -or ($IDs | Where-Object { $_ -notmatch '^\d+$' })) {
        Write-Warning "La seleccion contiene valores no validos."
        return
    }

    $IDs = @($IDs | ForEach-Object { [int]$_ })

    if (@($IDs | Select-Object -Unique).Count -ne $IDs.Count) {
        Write-Warning "No se permiten ID repetidos."
        return
    }

    $SelectedReports = @()

    foreach ($ID in $IDs) {

        $Report = $Reports |
            Where-Object { [int]$_.ID -eq $ID } |
            Select-Object -First 1

        if (-not $Report) {
            Write-Warning "No existe el informe con ID $ID."
            return
        }

        $SelectedReports += $Report
    }

    return $SelectedReports
}

function Start-RemoteAudit {

    Clear-Host

    Write-Host "==========================================" -ForegroundColor Cyan
    Write-Host "       SYSAUDIT - AUDITORIA REMOTA" -ForegroundColor Cyan
    Write-Host "==========================================" -ForegroundColor Cyan

    try {

        $Equipo = Select-RemoteComputer

        if ($null -eq $Equipo) {
            Write-Host "Operacion cancelada." -ForegroundColor Yellow
            return
        }

        $SelectedReports = @(Select-RemoteReports)

        if ($SelectedReports.Count -eq 0) {
            Write-Host "No se seleccionaron informes." -ForegroundColor Yellow
            return
        }

        Write-Host "`n==========================================" -ForegroundColor Cyan
        Write-Host "          RESUMEN DE AUDITORIA" -ForegroundColor Cyan
        Write-Host "==========================================" -ForegroundColor Cyan

        Write-Host "Equipo: $($Equipo.Nombre)"
        Write-Host "Sistema: $($Equipo.Sistema)"
        Write-Host "Direccion IP: $($Equipo.DireccionIP)"
        Write-Host "Protocolo: $($Equipo.Protocolo)"

        Write-Host "`nInformes seleccionados:" -ForegroundColor Yellow

        $SelectedReports | ForEach-Object {
            Write-Host "[$($_.ID)] $($_.Nombre)"
            Write-Host "    Modulo: $($_.Modulo)"
            Write-Host "    Funcion: $($_.Funcion)"
        }

        Write-Host "`nFecha de solicitud: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"

        $Confirmation = Read-Host "`n¿Confirmar esta seleccion? (S/N)"

        if ($Confirmation -notmatch '^[sS]$') {
            Write-Host "Auditoria cancelada." -ForegroundColor Yellow
            return
        }

        Write-Host "`nSeleccion confirmada correctamente." -ForegroundColor Green
        Write-Host "La ejecucion de los informes se implementara en el siguiente paso."

    }
    catch {
        Write-Host "`nError: $($_.Exception.Message)" -ForegroundColor Red
    }
}