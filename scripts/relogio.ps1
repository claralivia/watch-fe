<#
.SYNOPSIS
  Compila, instala e mede a bateria do app de notificações no Galaxy Watch, usando o kit
  portátil (sem Android Studio). A pasta do kit vem da variável ANDROID_BUILD_TOOLS.

.EXAMPLE
  .\scripts\relogio.ps1 build                 # gera o APK
  .\scripts\relogio.ps1 parear                # pareia o PC com o relógio (uma vez por Wi-Fi/rede)
  .\scripts\relogio.ps1 conectar 192.168.0.50:41234
  .\scripts\relogio.ps1 instalar              # compila e instala/atualiza
  .\scripts\relogio.ps1 icones                # baixa os ícones dos apps que chegaram sem ícone
  .\scripts\relogio.ps1 icones com.nu.iphone  # ou de apps específicos (identificador do app no iOS)
  .\scripts\relogio.ps1 logs                  # acompanha os logs do app ao vivo
  .\scripts\relogio.ps1 bateria-zerar         # zera as estatísticas de bateria (início de uma medição)
  .\scripts\relogio.ps1 bateria-relatorio     # salva o relatório em medicoes\
#>
param(
    [Parameter(Position = 0, Mandatory = $true)]
    [ValidateSet('build', 'parear', 'conectar', 'instalar', 'icones', 'logs', 'bateria-zerar', 'bateria-relatorio', 'desinstalar')]
    [string]$Comando,

    # "conectar": IP:porta. "icones": identificadores de apps do iOS (opcional)
    [Parameter(Position = 1, ValueFromRemainingArguments = $true)]
    [string[]]$Argumentos
)
$Endereco = $Argumentos | Select-Object -First 1

$ErrorActionPreference = 'Stop'

$Kit = if ($env:ANDROID_BUILD_TOOLS) { $env:ANDROID_BUILD_TOOLS } else { Join-Path $HOME 'android-build-tools' }
$Adb = Join-Path $Kit 'sdk\platform-tools\adb.exe'
$Projeto = Split-Path $PSScriptRoot -Parent
$Apk = Join-Path $Projeto 'app\build\outputs\apk\release\app-release.apk'
$Pacote = 'com.watchfe.bridge'
$PastaIcones = Join-Path $Projeto 'app\src\main\assets\app_icons'

# Downloads an iPhone app's icon from the App Store (on the PC: the watch app has no internet)
# into the APK's assets, named after the bundle ID, which is how AppIconResolver finds it.
function BaixarIcone([string]$bundleId) {
    $jaTem = Get-ChildItem $PastaIcones | Where-Object { $_.BaseName -ieq $bundleId }
    if ($jaTem) { Write-Host "  $bundleId : já tem ícone"; return }
    foreach ($pais in 'br', 'us') {
        $r = Invoke-RestMethod "https://itunes.apple.com/lookup?bundleId=$([uri]::EscapeDataString($bundleId))&country=$pais"
        $app = $r.results | Select-Object -First 1
        if (-not $app) { continue }
        $url = $app.artworkUrl100 -replace '/\d+x\d+bb\.(jpg|png|webp)$', '/128x128bb.png'
        Invoke-WebRequest $url -OutFile (Join-Path $PastaIcones "$bundleId.png")
        Write-Host "  $bundleId : $($app.trackName)" -ForegroundColor Green
        return
    }
    Write-Host "  $bundleId : não está na App Store (app da Apple ou removido), fica com o ícone da categoria" -ForegroundColor Yellow
}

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
        Build
        ExigirRelogio
        Adb install -r $Apk
        Write-Host 'Instalado. Abra o app "WatchBridge" no relógio para dar as permissões e parear com o iPhone.' -ForegroundColor Green
    }

    'icones' {
        $ids = @($Argumentos | Where-Object { $_ })
        if (-not $ids) {
            # The app logs "Sem ícone: a,b,c" at startup and for every icon-less notification
            ExigirRelogio
            $ids = & $Adb logcat -d -s 'AppIcons:I' |
                Select-String 'Sem .{1,3}cone: (.+)$' |
                ForEach-Object { $_.Matches[0].Groups[1].Value -split ',' } |
                ForEach-Object { $_.Trim() } | Where-Object { $_ } | Sort-Object -Unique
        }
        if (-not $ids) {
            Write-Host 'Nenhum app sem ícone registrado. Abra o WatchBridge no relógio (ou espere uma notificação) e rode de novo.'
            return
        }
        Write-Host "Baixando ícones da App Store para $PastaIcones"
        foreach ($id in $ids) { BaixarIcone $id }
        Write-Host 'Pronto. Rode ".\scripts\relogio.ps1 instalar" para levar os ícones ao relógio.' -ForegroundColor Green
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
