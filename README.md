# watch-fe

Leva as notificações do iPhone para o **Galaxy Watch FE** pelo Bluetooth, usando os serviços que o
próprio iOS oferece a qualquer acessório pareado (ANCS para notificações e AMS para música).
**Não precisa instalar nada no iPhone** e nada sai do relógio: o app não tem permissão de internet.

> Adaptação do [WatchBridge](https://github.com/rajtiwariee/watchbridge), de Raj Tiwari (MIT), a
> partir do fork [Irwanripansyahh/watchbridge](https://github.com/Irwanripansyahh/watchbridge).
> A base do protocolo e das telas é deles.

![Telas do app no formato do relógio](docs/telas.png)

<sub>Capturas do app rodando em emulador, com um contato de exemplo.</sub>

## O que eu mudei

- **Sem internet:** as permissões de rede e de instalação de pacotes são removidas no manifesto.
- **Sem auto-atualização:** o fork baixava e instalava APKs sozinho. Aqui, só um APK compilado e
  assinado por quem instalou consegue atualizar o app.
- **Ícones offline**, embutidos no APK, incluindo apps usados no Brasil.
- **Bateria:** removido o wakelock de 10 minutos, e o anúncio Bluetooth de pareamento dura no
  máximo 3 minutos.
- **Filtro por app:** cada app que já notificou pode ser silenciado. Chamadas sempre passam.
- **Em português**, com textos de mensagem completos (até 1024 bytes).

## O que funciona

- Notificações do iPhone com nome do app, ícone e texto. Dispensar no relógio dispensa no iPhone.
- Aceitar ou recusar chamadas e, se quiser, falar pelo relógio.
- Controle de música (app, bloco e controles de mídia) e disparador da câmera.
- Bloco com o nome e a bateria do iPhone.
- Reconexão automática quando o iPhone volta ao alcance ou o relógio reinicia.

Por limitação do iOS, **não** dá para responder mensagens, iniciar chamadas nem sincronizar saúde.

## Tecnologias

Kotlin · Wear OS · Jetpack Compose · Tiles · Nordic BLE · Coroutines

## Como instalar

Precisa do JDK 17, do Android SDK 34 e do `adb`. O script `scripts/relogio.ps1` espera o kit na
pasta `android-build-tools` do usuário, ou na pasta indicada em `ANDROID_BUILD_TOOLS`.

1. No relógio, ative as opções do desenvolvedor (Sobre o relógio → Software → toque 7 vezes em
   "Versão do software") e depois a **Depuração sem fio**. Relógio e PC na mesma rede.
2. No PC, na pasta do projeto:
   ```powershell
   .\scripts\relogio.ps1 parear
   .\scripts\relogio.ps1 conectar <IP:porta>
   .\scripts\relogio.ps1 instalar
   ```
3. No relógio, abra o **WatchBridge**, aceite as permissões e toque em parear.
4. No iPhone, em Ajustes → Bluetooth, toque em **WatchBridge**, aceite o pareamento e permita
   **Compartilhar Notificações do Sistema**.

Depois disso a depuração sem fio pode ser desligada.

## Licença

[MIT](LICENSE). O aviso de direitos autorais do projeto original é mantido.
