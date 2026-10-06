<#
.SYNOPSIS
  Compila, instala e mede a bateria do app de notificações no Galaxy Watch, usando o kit
  portátil em C:\Users\User\android-build-tools (sem Android Studio).

.EXAMPLE
  .\scripts\relogio.ps1 build                 # gera o APK
  .\scripts\relogio.ps1 parear                # pareia o PC com o relógio (uma vez por Wi-Fi/rede)
  .\scripts\relogio.ps1 conectar 192.168.0.50:41234
  .\scripts\relogio.ps1 instalar              # compila (se preciso) e instala/atualiza
  .\scripts\relogio.ps1 logs                  # acompanha os logs do app ao vivo
  .\scripts\relogio.ps1 bateria-zerar         # zera as estatísticas de bateria (início de uma medição)
  .\scripts\relogio.ps1 bateria-relatorio     # salva o relatório em medicoes\
#>
param(
    [Parameter(Position = 0, Mandatory = $true)]
    [ValidateSet('build', 'parear', 'conectar', 'instalar', 'logs', 'bateria-zerar', 'bateria-relatorio', 'desinstalar')]
    [string]$Comando,

    [Parameter(Position = 1)]
    [string]$Endereco
)

$ErrorActionPreference = 'Stop'

$Kit = 'C:\Users\User\android-build-tools'
$Adb = Join-Path $Kit 'sdk\platform-tools\adb.exe'
$Projeto = Split-Path $PSScriptRoot -Parent
$Apk = Join-Path $Projeto 'app\build\outputs\apk\release\app-release.apk'
$Pacote = 'com.watchfe.bridge'

function Build {
    $env:JAVA_HOME = Join-Path $Kit 'jdk'
    Push-Location $Projeto
    try {
        & .\gradlew.bat :app:assembleRelease --console=plain
        if ($LASTEXITCODE -ne 0) { throw 'Build falhou' }
    } finally {
        Pop-Location
    }
    Write-Host "APK: $Apk" -ForegroundColor Green
}

function Adb {
    & $Adb @args
    if ($LASTEXITCODE -ne 0) { throw "adb $($args -join ' ') falhou" }
}

# The same watch can show up twice (by IP and by mDNS name), which makes plain "adb install"
# fail with "more than one device": pin every later adb call to one serial, preferring the IP.
function ExigirRelogio {
    $seriais = & $Adb devices | Select-String -Pattern '^(\S+)\tdevice$' | ForEach-Object { $_.Matches[0].Groups[1].Value }
    if (-not $seriais) {
        throw 'Nenhum relógio conectado. Rode "parear" e depois "conectar <ip:porta>" (veja o README).'
    }
    $serial = ($seriais | Where-Object { $_ -match '^\d+\.\d+\.\d+\.\d+:\d+$' } | Select-Object -First 1)
    if (-not $serial) { $serial = $seriais | Select-Object -First 1 }
    $env:ANDROID_SERIAL = $serial
}

switch ($Comando) {
    'build' { Build }

    'parear' {
        Write-Host 'No relógio: Configurações > Opções do desenvolvedor > Depuração sem fio > Parear novo dispositivo'
        $ipPorta = Read-Host 'IP:porta mostrado na tela de pareamento'
        $codigo = Read-Host 'Código de 6 dígitos'
        Adb pair $ipPorta $codigo
        Write-Host 'Pareado. Agora rode: .\scripts\relogio.ps1 conectar <IP:porta da tela principal de Depuração sem fio>'
    }

    'conectar' {
        if (-not $Endereco) { $Endereco = Read-Host 'IP:porta da tela principal de Depuração sem fio' }
        Adb connect $Endereco
        Adb devices
    }

    'instalar' {
        if (-not (Test-Path $Apk)) { Build }
        ExigirRelogio
        Adb install -r $Apk
        Write-Host 'Instalado. Abra o app "WatchBridge" no relógio para dar as permissões e parear com o iPhone.' -ForegroundColor Green
    }

    'logs' {
        ExigirRelogio
        & $Adb logcat -v time 'WatchBridgeService:V' 'ConnStateMachine:V' 'BleConnectionManager:V' 'BleAdvertiser:V' 'AncsNotifPipeline:V' 'BootReceiver:V' '*:S'
    }

    'bateria-zerar' {
        ExigirRelogio
        Adb shell dumpsys batterystats --reset
        $nivel = (& $Adb shell dumpsys battery | Select-String '^\s*level:' | Select-Object -First 1).Line.Trim()
        Write-Host "Estatísticas zeradas em $(Get-Date -Format 'dd/MM HH:mm'). Bateria: $nivel" -ForegroundColor Green
        Write-Host 'Desconecte o relógio do carregador e use normalmente. Rode "bateria-relatorio" depois de ~24 h.'
    }

    'bateria-relatorio' {
        ExigirRelogio
        $pasta = Join-Path $Projeto 'medicoes'
        New-Item -ItemType Directory -Force $pasta | Out-Null
        $arquivo = Join-Path $pasta ("bateria-{0}.txt" -f (Get-Date -Format 'yyyyMMdd-HHmm'))
        & $Adb shell dumpsys batterystats --charged $Pacote | Out-File -Encoding utf8 $arquivo
        & $Adb shell dumpsys battery | Out-File -Append -Encoding utf8 $arquivo
        Write-Host "Relatório salvo em $arquivo" -ForegroundColor Green
        # Resumo: consumo estimado do app e total desde o reset
        Select-String -Path $arquivo -Pattern 'Estimated power use', 'Capacity:', 'Computed drain', "Uid u0a\d+:.*", 'level:' |
            Select-Object -First 12 | ForEach-Object { $_.Line.Trim() }
    }

    'desinstalar' {
        ExigirRelogio
        Adb uninstall $Pacote
    }
}
