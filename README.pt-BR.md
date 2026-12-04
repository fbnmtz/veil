# Veil (lock screen)

[English](README.md)

![Veil (lock screen) — tela de bloqueio e painel de configuração](preview.png)

Veil é um clone do plugin `omarchy.lock` com uma tela de bloqueio personalizável: escolha o fundo do tema (imagem ou vídeo intro/loop/arquivo), defina exatamente quais widgets aparecem e personalize a caixa de senha. Sem "modelos" pré-configurados. O painel de configuração da barra faz parte deste mesmo plugin: ao habilitar `veil`, ele já vem junto. Nada aqui mexe em `/usr/share/omarchy`; a autenticação (PAM / impressão digital / `WlSessionLock`) continua igual à original.


- **ID do plugin:** `veil`
- **Tipos:** `service` (lock) e `bar-widget` (painel de configuração)
- **Configuração:** `~/.config/omarchy/lock.json` — o único arquivo que este plugin escreve na configuração; pôsteres de vídeo ficam em cache em `~/.cache/omarchy/lock-poster`

## Requisitos

- Omarchy com o shell Quattro baseado em Quickshell e Hyprland.
- `bash` e `python3`, além dos helpers do Omarchy já presentes no `PATH`: `omarchy`, `omarchy-shell`, `omarchy-weather-status`, `omarchy-system-stats` e `omarchy-system-wake`.
- Opcional: `curl` e acesso à rede para o widget de câmbio (Frankfurter) e o clima (wttr.in); QtMultimedia para vídeos de intro/loop do tema. Os demais widgets leem fontes locais (`/proc`, `df`, UPower).
- Sem root e sem elevação de privilégio; PAM, impressão digital e `WlSessionLock` não são alterados. Nada é instalado fora da pasta do plugin e do `lock.json`.

## Instalação

```bash
omarchy plugin add https://github.com/fbnmtz/veil.git --enable
```

Ou manualmente:

```bash
git clone https://github.com/fbnmtz/veil.git ~/.config/omarchy/plugins/veil
omarchy-shell shell rescanPlugins
omarchy plugin enable veil --section right
```

Valide a pasta quando quiser com `omarchy plugin validate ~/.config/omarchy/plugins/veil`. Como o manifest declara `omarchy.clonedFrom: "omarchy.lock"`, chamadas destinadas à lock original são roteadas para o Veil enquanto ele estiver habilitado.

## Arquivos

- `LockView.qml` — interface da lock (herdada do original, com os novos widgets)
- `LockConfig.qml` — lê e observa `~/.config/omarchy/lock.json`
- `Presets.js` — widgets padrão e merge dos defaults
- `Stats.qml`, `StatsModel.js`, `stats.sh` — fonte única dos dados dos widgets
- `ValueWidget.qml`, `WidgetHost.qml`, `Zone.qml` — renderização dos widgets
- `graphics/` — `Gauge`, `Bar`, `Pie`, `Sparkline`
- `VideoLayer.qml`, `video-path.sh` — imagem nítida do tema ou vídeo da intro/loop
- `Service.qml` — serviço de lock (PAM/fingerprint, fundo, blank por ociosidade, stats compartilhadas); injeta `config` e `stats` nas duas `LockView`
- `Panel.qml`, `Config.js`, `lockctl.py`, `i18n/` — widget da barra que configura `lock.json`
- `CREDITS.md` — créditos dos assets incluídos

## Configuração do usuário

Edite:

```bash
nano ~/.config/omarchy/lock.json
```

A mudança é aplicada **sem reiniciar o shell**: `LockConfig.qml` usa `Quickshell.Io.FileView`. Se o JSON estiver inválido, os defaults são usados e um aviso vai para o journal. Alterações no código QML do plugin exigem `omarchy restart shell` (o plugin é `keepLoaded`).

Exemplo completo:

```json
{
  "background": {
    "source": "theme",
    "imagePath": "",
    "videoKind": "intro",
    "videoIndex": 0,
    "videoPath": "",
    "blur": 0,
    "dim": 0.35,
    "scrim": true,
    "animation": "glint"
  },
  "password": {
    "style": "outline",
    "width": 381,
    "height": 67,
    "radius": -1,
    "borderWidth": 3,
    "padding": 18,
    "background": "",
    "borderColor": "",
    "textColor": "",
    "placeholderColor": "",
    "fontScale": 1.0
  },
  "animations": { "enabled": true, "glint": true, "fade": 220 },
  "clock": { "seconds": false },
  "display": { "blankAfterSeconds": 180 },
  "currency": { "from": "USD", "to": "BRL" }
}
```

Se `widgets` não estiver presente, um conjunto padrão (relógio, data, clima) é usado. Para personalizar, adicione um array `widgets` (exemplo mais abaixo).

## Widget na barra (`veil`)

Além de editar o JSON na mão, o plugin traz um widget na barra com o mesmo visual dos painéis do Omarchy (ícone de cadeado, `PanelHero`, chips, switches e sliders). Ele vive junto do lock em `~/.config/omarchy/plugins/veil/` e grava sempre no mesmo `~/.config/omarchy/lock.json` — sem arquivo paralelo e sem reiniciar o shell. O `manifest.json` declara `service` e `bar-widget`, então habilitar o plugin já disponibiliza os dois.

- **Clique esquerdo:** abre o painel; **clique direito:** abre a prévia da lock.
As abas ficam no topo do painel, logo abaixo do cabeçalho, e a janela foi reduzida para `560×700`. O cabeçalho mostra **Tema atual · NOME** antes dos controles.

- **Tipo** (`type`): escolha o fundo — **imagem do tema** (opcionalmente uma imagem específica do `backgrounds/` do tema ativo, ou **Imagem atual do tema**) ou **vídeo** (`intro` / `loop` / `arquivo`, índice da intro e caminho absoluto). Sem modelos de layout pré-configurados.
- **Widgets** (`widgets`): escolha quais dos dezesseis widgets aparecem e em qual zona da lock cada um fica. O botão **Restaurar widgets padrão** apaga a personalização e devolve o conjunto padrão.
- **Aparência:** animações, glint, véu, segundos no relógio, transição (ms) e escurecimento.
- **Senha** (`password`): estilo e personalização da caixa de senha.
- **Tela:** botões com `30 s`, `1 min`, `3 min` e `5 min` para apagar após o travamento; marque **Tempo personalizado** para digitar qualquer valor em segundos (`0` = nunca).
- Os controles de ação (prévia, sair da prévia, recarregar JSON e barra/tray) ficam no cabeçalho do painel; não há mais aba **Ações**.

Ao trocar de aba o conteúdo volta ao topo, então cada grupo aparece inteiro sem rolagem longa.

### Prints do painel de configuração

As abas do painel, capturadas no tamanho reduzido da janela (`560×700`):

| Aba | Print |
|---|---|
| **Tipo** | ![Painel, aba Tipo](screenshots/panel-type.png) |
| **Widgets** | ![Painel, aba Widgets](screenshots/panel-widgets.png) |
| **Aparência** | ![Painel, aba Aparência](screenshots/panel-appearance.png) |
| **Tela** | ![Painel, aba Tela](screenshots/panel-display.png) |

O botão **Esconder/Mostrar** no cabeçalho move o widget entre a barra e a gaveta da bandeja (`tray`). O mesmo se faz pela linha de comando:

```bash
omarchy bar move veil tray   # some da barra, fica na gaveta
omarchy bar move veil right  # volta a ficar sempre visível
```

O painel também responde por IPC, útil em scripts:

```bash
omarchy-shell veil status
omarchy-shell veil location
omarchy-shell veil tab
omarchy-shell veil setTab type       # type | widgets | appearance | display | password
omarchy-shell veil setBool animations.enabled false
omarchy-shell veil setInt display.blankAfterSeconds 300
omarchy-shell veil setValue animations.fade '240'
omarchy-shell veil preview
```

Todas as escritas passam por `lockctl.py`, que valida chave e tipo antes de gravar; valores inválidos nem chegam ao arquivo. Catálogos `i18n/en.json` e `i18n/pt-BR.json` acompanham o idioma do shell.

## Zonas (`zone`)

`top-left`, `top-center`, `top-right`, `left`, `right`, `bottom-left`, `bottom-center`, `bottom-right` e `belly`.

`order` controla a ordem dentro da zona. `size: "hero"` deixa o relógio bem grande.

## Widgets (`type`)

| `type` | Dado | Padrão | Observação |
|---|---|---|---|
| `clock` | hora local | sim | `clock.seconds` liga segundos |
| `date` | data curta em pt-BR | sim | — |
| `weather` | `omarchy-weather-status` | sim | wttr.in, 10 min, mantém último valor se falhar |
| `cpu` | `omarchy-system-stats --bar-widget` | padrão | delta de `/proc/stat`, 2 s |
| `memory` | mesmo comando | padrão | 2 s |
| `disk` | `df -P /` | padrão | 2 s |
| `battery` | UPower | quando presente | some sozinho em desktop sem bateria |
| `currency` | Frankfurter API | padrão | 1 h, `currency.from/to`, mantém último valor |
| `notifications` | `omarchy-shell -q notifications count` | desligado | **só o número**; nunca títulos ou conteúdo |
| `uptime` | `/proc/uptime` | desligado | `up 1h 13m` |
| `ip` | `ip route get 1.1.1.1` | desligado | mostra o IP local — use por conta própria |
| `hostname` | `hostname -s` | desligado | nome curto da máquina |
| `load` | `/proc/loadavg` | desligado | média de carga de 1 minuto |
| `diskFree` | `df -PB1 /` | desligado | espaço livre na partição raiz |
| `memoryUsed` | `/proc/meminfo` | desligado | usado/total em GiB |
| `network` | `/proc/net/dev` | desligado | taxas de download e upload por segundo |

Nada de notificações é exibido por padrão. Mesmo ligado, o widget mostra apenas a contagem de cartões; textos de 2FA/mensagens nunca são lidos. Os cinco widgets novos também são opcionais: eles não estão no conjunto padrão e só aparecem se você ligá-los na aba Widgets.

### Personalização pela aba Widgets

A aba **Widgets** permite montar um layout próprio sem editar o JSON na mão. Cada um dos dezesseis tipos acima ocupa **uma única linha compacta**, com interruptor (visível ou não), seletor de posição, tamanho da fonte e cor. `fontPx: 0` mantém o tamanho automático; a cor **Automática** usa o branco padrão. As mudanças são gravadas em `~/.config/omarchy/lock.json` como um array explícito:

```json
"widgets": [
  { "id": "clock", "type": "clock", "zone": "top-right", "style": "text", "order": 0, "enabled": true, "fontPx": 90, "color": "#ea1821" },
  { "id": "date", "type": "date", "zone": "top-right", "style": "text", "order": 1, "enabled": false },
  { "id": "hostname", "type": "hostname", "zone": "top-left", "style": "text", "order": 0, "enabled": true, "fontPx": 20 }
]
```

Quando `widgets` existe, ele define o layout; quando não existe, o conjunto padrão (relógio, data, clima) é usado. O botão **Restaurar widgets padrão** remove a chave e devolve o conjunto padrão. `lockctl.py` valida tipos, zonas, estilos, ordem, cores e tamanho da fonte antes de gravar, e aceita `null` para essa restauração.

## Estilos (`style`)

- `text` — sem moldura, texto puro (padrão)
- `card` — cartão com fundo translúcido
- `gauge` — anel percentual (CPU, memória, disco, bateria)
- `pie` — pizza percentual
- `bar` — barra horizontal percentual
- `sparkline` — histórico recente de CPU

Um widget também pode ter `"color": "#RRGGBB"` para usar uma cor própria no texto e nos gráficos. Sem esse campo, usa a cor padrão do widget.

Exemplo de `widgets` explícito:

```json
"widgets": [
  { "id": "relogio", "type": "clock", "zone": "top-left", "style": "text", "order": 0, "size": "hero" },
  { "id": "data", "type": "date", "zone": "top-left", "style": "text", "order": 1 },
  { "id": "memoria", "type": "memory", "zone": "top-right", "style": "pie", "order": 0 },
  { "id": "uptime", "type": "uptime", "zone": "bottom-left", "style": "text", "order": 0 },
  { "id": "bandeja", "type": "notifications", "zone": "bottom-right", "style": "card", "order": 0 }
]
```

O `id` só precisa ser único; `type`, `zone`, `style` e `order` é o que importa.

## Fundo

### Imagem do tema (padrão)

```json
"background": { "source": "theme", "imagePath": "", "blur": 0, "dim": 0.35, "scrim": true }
```

A imagem é o fundo atual do tema ativo, em foco. `imagePath` pode apontar para uma imagem específica na lock (caminho absoluto); vazio usa o fundo do tema. `blur` entre `0` e `1` reativa um desfoque suave; `dim` controla o escurecimento na base, onde ficam os widgets.

### Vídeo da intro/loop do tema

```json
"background": {
  "source": "video",
  "videoKind": "intro",
  "videoIndex": 0,
  "videoPath": "",
  "animation": "none"
}
```

- `videoKind: "intro"` pega `backgrounds/intros/` do tema ativo.
- `videoKind: "loop"` pega `backgrounds/loops/` (se o tema tiver).
- `videoKind: "file"` usa `videoPath` com caminho absoluto — **sem `~`**, o QML não expande tilde.
- `videoIndex` escolhe qual arquivo, em ordem alfabética (começa em `0`).

O vídeo toca **dentro da superfície de lock**, mudo e em loop, via `QtMultimedia`. A transparência para ver o desktop abaixo não é confiável: a spec de session-lock exige opacidade, então o plugin reproduz o vídeo ele mesmo. Se o vídeo falhar, a imagem estática do tema continua no lugar.

Quando `omarchy toggle animations` está off (`Style.reduceMotion`), o vídeo para e o poster estático volta — igual à política do OWE para loops.

## Caixa de senha (`password`)

Personalize a caixa de senha da tela de bloqueio. **Estilo** (`style`) selecionável:

- `outline` (padrão) — caixa com borda
- `filled` — caixa preenchida
- `underline` — sem caixa, borda inferior
- `minimal` — sem borda nem preenchimento
- `pill` — totalmente arredondada
- `glass` — preenchimento translúcido

Personalização (também na aba **Senha**; gravada por `lockctl.py`):

```json
"password": {
  "style": "pill",
  "width": 420,
  "height": 80,
  "radius": -1,
  "borderWidth": 2,
  "padding": 24,
  "background": "#112233",
  "borderColor": "#aabbcc",
  "textColor": "#ffffff",
  "placeholderColor": "#888888",
  "fontScale": 1.2
}
```

- `width` 200–1200 (padrão 381); `height` 32–200 (padrão 67).
- `radius` -1 = segue o tema (`Style.cornerRadius`); `pill` usa `height/2`; 0–200.
- `borderWidth` -1 = padrão do estilo; 0–12.
- `padding` 0–60 (padrão 18).
- `background` / `borderColor` / `textColor` / `placeholderColor`: `""` = tema; `#RGB`, `#RRGGBB`, `#AARRGGBB`.
- `fontScale` 0.5–2.0 (padrão 1.0).
- O estado de erro ainda usa `lock.border-error`, salvo `borderColor` explícito; impressão digital, PAM e `WlSessionLock` intactos.

## Animação

- `animations.enabled: false` desliga glint e fade.
- `animations.glint: false` desliga só a faixa de luz.
- `animations.fade` é a duração do fade dos widgets em ms (padrão `220`).
- `background.animation: "glint"` é o que ativa a faixa; `"none"` desativa.

Todas passam por `Style.duration()`, então respeitam `omarchy toggle animations`.

## Tempo antes de apagar a tela (screen off)

Por padrão, a lock apaga o **backlight do display e do teclado** após **180 s (3 min)** sem nenhum input. Isso é configurável:

```json
"display": {
  "blankAfterSeconds": 180
}
```

- Valor em **segundos**; qualquer número inteiro >= 0.
- `0` desliga o apagamento: a tela permanece acesa enquanto a lock estiver ativa (útil para assistir a intro/loop em vídeo).
- Valores inválidos ou negativos caem para `180`.
- A mudança vale na hora, mesmo com a sessão travada (`lock.json` é observado).
- Isso **não suspende o sistema**, só apaga a tela. Qualquer input chama `omarchy-system-wake`, reacende o display e rearma a contagem.
- Após um `resume`, a contagem é mais curta (no máximo 15 s) e nunca maior que o tempo escolhido — o mesmo comportamento do plugin original, só que ajustado ao seu valor.

O plugin original `omarchy.lock` tinha esse prazo fixo em **5 s** e não oferecia config. Aqui ele virou opção do `lock.json`.

> Esse timer só atua **depois que a lock aparece**. O tempo para chegar à lock (screensaver / travar a sessão) é do sistema Omarchy, em `~/.config/omarchy/shell.json`:
>
> ```json
> "idle": { "screensaver": 150, "lock": 300 }
> ```
>
> 150 s para o screensaver e 300 s para travar, antes da contagem do plugin começar.

## Testar / prévia

```bash
omarchy shell lock preview          # prévia sem travar a sessão
omarchy shell lock hidePreview
omarchy shell lock status           # mostra configPath
omarchy restart shell               # só depois de editar QML do plugin
```

## Remover

```bash
omarchy plugin remove veil --yes
```

Isso desabilita o plugin, remove o checkout e volta ao `omarchy.lock` original por causa do `omarchy.clonedFrom`. Seu `~/.config/omarchy/lock.json` permanece no lugar; apague-o manualmente se quiser voltar aos padrões originais.

## Origem e licença

O código do Veil é MIT — veja [`LICENSE`](LICENSE). Ele é derivado do `omarchy.lock` do Omarchy (MIT, © David Heinemeier Hansson); o aviso do upstream está preservado no `LICENSE`.

Algumas imagens incluídas têm procedência adicional, documentada em [`CREDITS.pt-BR.md`](CREDITS.pt-BR.md).
