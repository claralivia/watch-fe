# watch-fe: notificações do iPhone no Galaxy Watch FE

App Wear OS que leva as notificações do iPhone para o Galaxy Watch FE pelo Bluetooth, usando
os serviços que o próprio iOS oferece a qualquer acessório pareado (ANCS para notificações e
AMS para música). **Não precisa instalar nada no iPhone.**

Baseado no [WatchBridge](https://github.com/rajtiwariee/watchbridge) (MIT, Raj Tiwari) e no
fork [Irwanripansyahh/watchbridge](https://github.com/Irwanripansyahh/watchbridge)
(commit `4f3981f`). A documentação original está em [docs/README-upstream.md](docs/README-upstream.md).

## O que muda em relação ao fork

- **Sem internet.** As permissões `INTERNET`, `ACCESS_NETWORK_STATE`, `CHANGE_NETWORK_STATE` e
  `REQUEST_INSTALL_PACKAGES` são removidas à força (`tools:node="remove"`). Nada sai do relógio.
- **Sem auto-atualização.** O fork baixava e instalava APKs do GitHub sem perguntar. Aqui, só
  um APK compilado e assinado neste PC consegue atualizar o app.
- **Ícones só offline:** ficam embutidos no APK. Apps sem ícone embutido usam o ícone da categoria.
- **ID próprio** (`com.watchfe.bridge`), para nunca conflitar com o APK original.
- **Bateria:**
  - removido o wakelock de 10 min que o serviço segurava ao iniciar;
  - o anúncio Bluetooth de pareamento, que é o modo de maior consumo, agora dura no máximo 3 minutos.
- **Filtro por app:** em Configurações → APPS, cada app que já notificou pode ser silenciado.
  As chamadas sempre passam.
- Configurações e status em português.

## O que funciona (herdado do fork)

- Notificações de todos os apps do iPhone, como WhatsApp e Instagram, com nome do app, ícone e
  texto. Dispensar no relógio dispensa no iPhone.
- **Chamadas:** aceitar ou recusar. Opcionalmente, falar pelo relógio como fone Bluetooth.
- **Controle de música do iPhone:** app "Music Control", bloco (tile) e controles de mídia do relógio.
- **Disparador da câmera do iPhone** (app "Camera Remote").
- **Bloco de conexão,** com o nome e a bateria do iPhone.
- **Reconexão automática:** volta sozinha quando o iPhone entra no alcance, quando o Bluetooth
  liga e depois que o relógio reinicia.

**Não funciona (limitação do iOS):** responder mensagens, iniciar chamadas e sincronizar saúde.

## Pré-requisitos (já instalados neste PC)

O mesmo kit portátil do projeto `assistente-voz-central`, sem Android Studio:
`C:\Users\User\android-build-tools`, com o JDK 17, o Android SDK 34, o Gradle 8.7 e o adb.

## Instalação

1. **No relógio, ative as Opções do desenvolvedor:** Configurações → Sobre o relógio →
   Software → toque 7 vezes em "Versão do software".
2. **Ative a depuração sem fio:** Configurações → Opções do desenvolvedor → Depuração ADB e
   Depuração sem fio. O relógio e o PC precisam estar no mesmo Wi-Fi.
3. **No PC (PowerShell, na pasta do projeto):**
   ```powershell
   .\scripts\relogio.ps1 parear                          # usa "Parear novo dispositivo" no relógio
   .\scripts\relogio.ps1 conectar <IP:porta da tela de Depuração sem fio>
   .\scripts\relogio.ps1 instalar
   ```
4. **No relógio, abra o app WatchBridge.** Aceite as permissões e toque em parear.
5. **No iPhone:** Ajustes → Bluetooth → toque em **WatchBridge**, aceite o pareamento e
   **permita "Compartilhar Notificações do Sistema"**.
6. **Para atender chamadas pelo relógio (opcional):** em Ajustes → Bluetooth do iPhone, o
   relógio deve aparecer como "Conectado".

Depois da instalação, a depuração sem fio pode ser desligada. Isso também economiza bateria.

## Plano de testes (bateria e estabilidade)

| Etapa | Como | Critério |
|---|---|---|
| Linha de base | Antes de instalar: `bateria-zerar`, 24 h de uso normal, depois `bateria-relatorio` | Anotar o % gasto em 24 h |
| Com o app | Mesmo procedimento, 24 h e depois 72 h | Aumento de até ~10–15% no gasto diário |
| Fora de alcance | Deixar o iPhone em casa por 1 h e voltar | Reconecta sozinho em até ~1 min |
| iPhone reiniciado | Reiniciar o iPhone | Volta a receber sem abrir o app |
| Relógio reiniciado | Reiniciar o relógio | Volta a receber sem abrir o app |
| Rajada | 20+ mensagens num grupo do WhatsApp | Nenhuma travada, nenhuma notificação perdida |
| Chamada | Receber, recusar e atender | A tela de chamada aparece e some corretamente |
| Noite | Dormir com o relógio | Sem desconexões que não se recuperam |

Para diagnosticar, rode `.\scripts\relogio.ps1 logs`. Os relatórios de bateria ficam em
`medicoes/`, que não vai para o git.

## Limites conhecidos

- O relógio continua pareado com o Redmi usado na configuração inicial e pode tentar
  reconectar a ele, gastando bateria. A linha de base vai mostrar quanto isso pesa.
  **Não resete o relógio:** sem um Android compatível, não dá para configurá-lo de novo.
- O Wear OS pode encerrar serviços em segundo plano. Se as notificações pararem, abra o app ou
  use o botão "Reconectar" do bloco de conexão.
- Para incluir ícones de mais apps (bancos brasileiros, por exemplo), edite e rode
  `scripts/fetch_app_icons.py` no PC (precisa de Python). Ele baixa os ícones para dentro do APK.
