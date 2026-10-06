<#
.SYNOPSIS
  Escaneia anúncios Bluetooth LE pelo adaptador do PC e mostra os do relógio (nome
  "WatchBridge"/"Galaxy Watch" ou pedido do serviço ANCS), para conferir se o pareamento
  está no ar. Compila scripts\BleScan.cs com o csc.exe do .NET Framework (já vem no Windows).

.EXAMPLE
  .\scripts\escanear-ble.ps1 -Segundos 15
#>
param([int]$Segundos = 20)

$ErrorActionPreference = 'Stop'
$fonte = Join-Path $PSScriptRoot 'BleScan.cs'
$exe = Join-Path $PSScriptRoot 'BleScan.exe'
$fx = 'C:\Windows\Microsoft.NET\Framework64\v4.0.30319'
$winmd = 'C:\Windows\System32\WinMetadata'

if (-not (Test-Path $exe) -or (Get-Item $fonte).LastWriteTime -gt (Get-Item $exe).LastWriteTime) {
    & "$fx\csc.exe" -nologo -nowarn:162 "-out:$exe" `
        "-r:$winmd\Windows.Devices.winmd" "-r:$winmd\Windows.Foundation.winmd" "-r:$winmd\Windows.Storage.winmd" `
        "-r:$fx\System.Runtime.WindowsRuntime.dll" "-r:$fx\System.Runtime.InteropServices.WindowsRuntime.dll" `
        "-r:$fx\System.Runtime.dll" $fonte
    if ($LASTEXITCODE -ne 0) { throw 'Falha ao compilar BleScan.cs' }
}

& $exe $Segundos
