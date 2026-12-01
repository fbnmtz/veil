# Veil — lock screen personalizada

[English](README.md)

![Veil — lock screen e painel de configuração](preview.png)

Veil é um clone do plugin `omarchy.lock` com modelos de layout, widgets configuráveis e fundo em vídeo. O painel de configuração da barra faz parte deste mesmo plugin: ao habilitar `veil`, ele já vem junto. Nada aqui mexe em `/usr/share/omarchy`; a autenticação (PAM / impressão digital / `WlSessionLock`) continua igual à original.

Os modelos com prefixo `qy-` são adaptações dos layouts do projeto [qylock](https://github.com/Darkkal44/qylock), de [Darkkal44](https://github.com/Darkkal44). O QML e a autenticação do upstream não foram copiados; os fundos originais do repositório estão incluídos como opção, com créditos e licença em [`CREDITS.pt-BR.md`](CREDITS.pt-BR.md).

- **ID do plugin:** `veil`
- **Tipos:** `service` (lock) e `bar-widget` (painel de configuração)
- **Configuração:** `~/.config/omarchy/lock.json` — o único arquivo que este plugin escreve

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
- `Presets.js`, `QylockGeometry.js` — modelos de layout, paletas/âncoras qylock e merge dos defaults
- `Stats.qml`, `StatsModel.js`, `stats.sh` — fonte única dos dados dos widgets
- `ValueWidget.qml`, `WidgetHost.qml`, `Zone.qml` — renderização dos widgets
- `QylockAssets.js` — escolha opcional do fundo original por modelo `qy-*`
- `graphics/` — `Gauge`, `Bar`, `Pie`, `Sparkline`
- `VideoLayer.qml`, `video-path.sh` — imagem nítida do tema ou vídeo da intro/loop
- `Service.qml` — original; apenas injeta `config` e `stats` nas duas `LockView`
- `Panel.qml`, `Config.js`, `lockctl.py`, `i18n/` — widget da barra que configura `lock.json`
- `CREDITS.md`, `LICENSE.qylock`, `backgrounds/qylock/` — créditos, licença e fundos originais opcionais do qylock

## Configuração do usuário

Edite:

```bash
nano ~/.config/omarchy/lock.json
```

A mudança é aplicada **sem reiniciar o shell**: `LockConfig.qml` usa `Quickshell.Io.FileView`. Se o JSON estiver inválido, os defaults são usados e um aviso vai para o journal. Alterações no código QML do plugin exigem `omarchy restart shell` (o plugin é `keepLoaded`).

Exemplo completo:

```json
{
  "model": "dashboard",
  "background": {
    "source": "theme",
    "videoKind": "intro",
    "videoIndex": 0,
    "videoPath": "",
    "blur": 0,
    "dim": 0.35,
    "scrim": true,
    "animation": "glint",
    "qylockArt": false
  },
  "animations": {
    "enabled": true,
    "glint": true,
    "fade": 220
  },
  "clock": { "seconds": false },
  "display": { "blankAfterSeconds": 180 },
  "currency": { "from": "USD", "to": "BRL" }
}
```

Se `widgets` não estiver presente, ele vem do `model` escolhido. Para personalizar, adicione um array `widgets` (exemplo mais abaixo).

## Widget na barra (`veil`)

Além de editar o JSON na mão, o plugin traz um widget na barra com o mesmo visual dos painéis do Omarchy (ícone de cadeado, `PanelHero`, chips, switches e sliders). Ele vive junto do lock em `~/.config/omarchy/plugins/veil/` e grava sempre no mesmo `~/.config/omarchy/lock.json` — sem arquivo paralelo e sem reiniciar o shell. O `manifest.json` declara `service` e `bar-widget`, então habilitar o plugin já disponibiliza os dois.

- **Clique esquerdo:** abre o painel; **clique direito:** abre a prévia da lock.
As abas ficam no topo do painel, logo abaixo do cabeçalho, e a janela foi reduzida para `560×700`. O cabeçalho mostra **Tema atual · NOME** antes dos controles.

- **Tipo** (`type`): cinco modelos próprios (`minimal`, `classic`, `dashboard`, `cinema`, `status`), com descrição do ativo; logo abaixo, os controles de fundo (tema/vídeo, `intro` / `loop` / `arquivo`, índice da intro e caminho absoluto).
- **Widgets** (`widgets`): escolha quais dos dezesseis widgets aparecem e em qual zona da lock cada um fica. O botão **Restaurar layout do modelo** apaga a personalização e devolve o desenho do modelo ativo.
- **Aparência:** animações, brilho do relógio, véu, segundos no relógio, transição (ms) e escurecimento.
- **Tela:** botões com `30 s`, `1 min`, `3 min` e `5 min` para apagar após o travamento; marque **Tempo personalizado** para digitar qualquer valor em segundos (`0` = nunca).
- **qylock:** por último, oito modelos adaptados do projeto qylock e o interruptor **Fundo original do qylock**.
- Os controles de ação (prévia, sair da prévia, recarregar JSON e barra/tray) ficam no cabeçalho do painel; não há mais aba **Ações**.

Ao trocar de aba o conteúdo volta ao topo, então cada grupo aparece inteiro sem rolagem longa.

### Prints do painel de configuração

As cinco abas do painel, capturadas no tamanho reduzido da janela (`560×700`):

| Aba | Print |
|---|---|
| **Tipo** | ![Painel, aba Tipo](screenshots/panel-type.png) |
| **Widgets** | ![Painel, aba Widgets](screenshots/panel-widgets.png) |
| **Aparência** | ![Painel, aba Aparência](screenshots/panel-appearance.png) |
| **Tela** | ![Painel, aba Tela](screenshots/panel-display.png) |
| **qylock** | ![Painel, aba qylock](screenshots/panel-qylock.png) |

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
omarchy-shell veil setTab type       # type (ou model) | widgets | appearance | display | qylock
omarchy-shell veil setString model cinema
omarchy-shell veil setBool animations.enabled false
omarchy-shell veil setInt display.blankAfterSeconds 300
omarchy-shell veil setValue animations.fade '240'
omarchy-shell veil preview
```

Todas as escritas passam por `lockctl.py`, que valida chave e tipo antes de gravar; valores inválidos nem chegam ao arquivo. Catálogos `i18n/en.json` e `i18n/pt-BR.json` acompanham o idioma do shell.

## Modelos (`model`)

| Modelo | Desenho |
|---|---|
| `minimal` | hora/data/clima centralizados embaixo (padrão do plugin antes do clone) |
| `classic` | relógio e data no topo, clima embaixo |
| `dashboard` | relógio e data em cima à esquerda, CPU/memória/disco em cima à direita, clima embaixo à esquerda, câmbio embaixo à direita |
| `cinema` | relógio grande embaixo à esquerda, clima abaixo, CPU/memória/bateria embaixo à direita |
| `status` | barra de status: relógio, clima, CPU, memória, notificações e uptime |

### Modelos qylock

| Modelo | Origem no qylock | Desenho adaptado |
|---|---|---|
| `qy-material-you` | `material-you` | relógio central violeta, métricas em cima à direita |
| `qy-girl-pillow` | `girl-pillow` | relógio central em lavanda, clima na base |
| `qy-women-umbrella` | `women-umbrella` | relógio no topo à esquerda, rosa |
| `qy-man-bicycle` | `man-bicycle` | relógio no topo à esquerda, dourado |
| `qy-field` | `field` | relógio no topo à esquerda, âmbar e aço |
| `qy-nothing` | `nothing` | preto/branco/vermelho, relógio no topo à direita |
| `qy-nier-automata` | `nier-automata` | monocromático, relógio central e gráficos em pizza |
| `qy-windows7` | `windows_7` | azul Aero, relógio central e métricas na base |

Cada modelo `qy-*` também reproduz as **âncoras originais** do tema upstream: margens, cantos, largura das zonas e tamanho da fonte são convertidos da base 768p para a altura da tela (`QylockGeometry.js`). Assim, o relógio do `girl-pillow` fica no topo centralizado, o do `women-umbrella` no canto superior esquerdo, o do `windows7` na barra inferior, e assim por diante. O campo de senha, o PAM/a impressão digital e o `WlSessionLock` continuam sendo os do Omarchy — nenhum QML de autenticação do qylock foi copiado.

Por padrão, qualquer modelo `qy-*` já usa o **background original correspondente**, guardado em `backgrounds/qylock/` — o interruptor **Fundo original do qylock** na aba **qylock** vem marcado. Desligá-lo volta ao fundo do tema ativo do Omarchy, sem tocar na autenticação. Trocar para um modelo comum desmarca o interruptor automaticamente. Créditos e licença em [`CREDITS.pt-BR.md`](CREDITS.pt-BR.md).

#### Prints dos temas qylock

Capturados com o **fundo original de cada tema** (o padrão dos modelos `qy-*`), para comparar o resultado de cada adaptação. Os arquivos ficam em `screenshots/`; clique no nome para abrir em resolução maior.

| Modelo | Arquivo | Print |
|---|---|---|
| `qy-material-you` | [`qy-material-you.png`](screenshots/qy-material-you.png) | ![Print do tema qy-material-you](screenshots/qy-material-you.png) |
| `qy-girl-pillow` | [`qy-girl-pillow.png`](screenshots/qy-girl-pillow.png) | ![Print do tema qy-girl-pillow](screenshots/qy-girl-pillow.png) |
| `qy-women-umbrella` | [`qy-women-umbrella.png`](screenshots/qy-women-umbrella.png) | ![Print do tema qy-women-umbrella](screenshots/qy-women-umbrella.png) |
| `qy-man-bicycle` | [`qy-man-bicycle.png`](screenshots/qy-man-bicycle.png) | ![Print do tema qy-man-bicycle](screenshots/qy-man-bicycle.png) |
| `qy-field` | [`qy-field.png`](screenshots/qy-field.png) | ![Print do tema qy-field](screenshots/qy-field.png) |
| `qy-nothing` | [`qy-nothing.png`](screenshots/qy-nothing.png) | ![Print do tema qy-nothing](screenshots/qy-nothing.png) |
| `qy-nier-automata` | [`qy-nier-automata.png`](screenshots/qy-nier-automata.png) | ![Print do tema qy-nier-automata](screenshots/qy-nier-automata.png) |
| `qy-windows7` | [`qy-windows7.png`](screenshots/qy-windows7.png) | ![Print do tema qy-windows7](screenshots/qy-windows7.png) |

### Prints de cada modelo

Todos capturados com o **mesmo fundo** (wallpaper do tema ativo), para comparar só o layout. Os arquivos ficam em `screenshots/`; clique no nome do arquivo para abrir em resolução maior.

| Modelo | Arquivo | Desenho | Print |
|---|---|---|---|
| `minimal` | [`minimal.png`](screenshots/minimal.png) | hora, data e clima centralizados na base | ![Print do modelo minimal](screenshots/minimal.png) |
| `classic` | [`classic.png`](screenshots/classic.png) | relógio no topo, clima na base | ![Print do modelo classic](screenshots/classic.png) |
| `dashboard` | [`dashboard.png`](screenshots/dashboard.png) | relógio/data no topo à esquerda, CPU/memória/disco no topo à direita, clima e câmbio na base (modelo ativo) | ![Print do modelo dashboard](screenshots/dashboard.png) |
| `cinema` | [`cinema.png`](screenshots/cinema.png) | relógio grande na base à esquerda, clima abaixo, CPU/memória/bateria na base à direita | ![Print do modelo cinema](screenshots/cinema.png) |
| `status` | [`status.png`](screenshots/status.png) | barra de status: relógio e clima no topo, CPU, bandeja e memória no rodapé | ![Print do modelo status](screenshots/status.png) |

Para alternar entre eles, mude `"model"` em `~/.config/omarchy/lock.json`:

```bash
python3 -c "
import json,pathlib
p=pathlib.Path.home()/'.config/omarchy/lock.json'
d=json.loads(p.read_text()); d['model']='cinema'
p.write_text(json.dumps(d, indent=2)+'\n')
"
omarchy shell lock preview    # confere; depois: omarchy shell lock hidePreview
```

## Zonas (`zone`)

`top-left`, `top-center`, `top-right`, `left`, `right`, `bottom-left`, `bottom-center`, `bottom-right` e `belly` (usado pelos temas qylock).

`order` controla a ordem dentro da zona. `size: "hero"` deixa o relógio bem grande.

## Widgets (`type`)

| `type` | Dado | Padrão | Observação |
|---|---|---|---|
| `clock` | hora local | sim | `clock.seconds` liga segundos |
| `date` | data curta em pt-BR | sim | — |
| `weather` | `omarchy-weather-status` | sim | wttr.in, 10 min, mantém último valor se falhar |
| `cpu` | `omarchy-system-stats --bar-widget` | conforme modelo | delta de `/proc/stat`, 2 s |
| `memory` | mesmo comando | conforme modelo | 2 s |
| `disk` | `df -P /` | conforme modelo | 2 s |
| `battery` | UPower | quando presente | some sozinho em desktop sem bateria |
| `currency` | Frankfurter API | conforme modelo | 1 h, `currency.from/to`, mantém último valor |
| `notifications` | `omarchy-shell -q notifications count` | desligado | **só o número**; nunca títulos ou conteúdo |
| `uptime` | `/proc/uptime` | desligado | `up 1h 13m` |
| `ip` | `ip route get 1.1.1.1` | desligado | mostra o IP local — use por conta própria |
| `hostname` | `hostname -s` | desligado | nome curto da máquina |
| `load` | `/proc/loadavg` | desligado | média de carga de 1 minuto |
| `diskFree` | `df -PB1 /` | desligado | espaço livre na partição raiz |
| `memoryUsed` | `/proc/meminfo` | desligado | usado/total em GiB |
| `network` | `/proc/net/dev` | desligado | taxas de download e upload por segundo |

Nada de notificações é exibido por padrão. Mesmo ligado, o widget mostra apenas a contagem de cartões; textos de 2FA/mensagens nunca são lidos. Os cinco widgets novos também são opcionais: eles não entram em nenhum preset e só aparecem se você ligá-los na aba Widgets.

### Personalização pela aba Widgets

A aba **Widgets** permite montar um layout próprio sem editar o JSON na mão. Cada um dos dezesseis tipos acima ocupa **uma única linha compacta**, com interruptor (visível ou não), seletor de posição, tamanho da fonte e cor. `fontPx: 0` mantém o tamanho automático do modelo; a cor **Automática** usa o branco padrão. As mudanças são gravadas em `~/.config/omarchy/lock.json` como um array explícito:

```json
"widgets": [
  { "id": "clock", "type": "clock", "zone": "top-right", "style": "text", "order": 0, "enabled": true, "fontPx": 90, "color": "#ea1821" },
  { "id": "date", "type": "date", "zone": "top-right", "style": "text", "order": 1, "enabled": false },
  { "id": "hostname", "type": "hostname", "zone": "top-left", "style": "text", "order": 0, "enabled": true, "fontPx": 20 }
]
```

Quando `widgets` existe, ele vence o preset do `model`; quando não existe, o layout vem do modelo ativo. O botão **Restaurar layout do modelo** remove a chave e devolve o desenho original. `lockctl.py` valida tipos, zonas, estilos, ordem, cores e tamanho da fonte antes de gravar, e aceita `null` para essa restauração.

## Estilos (`style`)

- `text` — sem moldura, texto puro (padrão)
- `card` — cartão com fundo translúcido
- `gauge` — anel percentual (CPU, memória, disco, bateria)
- `pie` — pizza percentual
- `bar` — barra horizontal percentual
- `sparkline` — histórico recente de CPU

Um widget também pode ter `"color": "#RRGGBB"` para usar uma cor própria no texto e nos gráficos. É o que os modelos inspirados no qylock usam; sem esse campo, tudo continua branco.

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
"background": { "source": "theme", "blur": 0, "dim": 0.35, "scrim": true }
```

A imagem é a do tema ativo, em foco — sem o blur do plugin original. `blur` entre `0` e `1` reativa um desfoque suave; `dim` controla o escurecimento na base, onde ficam os widgets.

### Fundo original de um modelo qylock (opcional)

```json
"background": { "qylockArt": true }
```

Só tem efeito com um modelo `qy-*` ativo. Quando ligado, usa o arquivo em `backgrounds/qylock/` correspondente ao modelo; quando desligado, volta a valer o fundo do tema ativo (imagem ou vídeo). O vídeo do tema é pausado enquanto o fundo qylock está ativo. O veu e o `dim` continuam valendo para manter os widgets legíveis.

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
omarchy shell lock status           # mostra configPath e configModel
omarchy restart shell               # só depois de editar QML do plugin
```

## Remover

```bash
omarchy plugin remove veil --yes
```

Isso desabilita o plugin, remove o checkout e volta ao `omarchy.lock` original por causa do `omarchy.clonedFrom`. Seu `~/.config/omarchy/lock.json` permanece no lugar; apague-o manualmente se quiser voltar aos padrões originais.

## Origem e licença

O código do Veil é MIT — veja [`LICENSE`](LICENSE). Ele é derivado do `omarchy.lock` do Omarchy (MIT, © David Heinemeier Hansson); o aviso do upstream está preservado no `LICENSE`.

Os modelos `qy-` e os fundos opcionais em `backgrounds/qylock/` vêm do [qylock](https://github.com/Darkkal44/qylock) e são licenciados sob GNU GPL v3 (texto completo em [`LICENSE.qylock`](LICENSE.qylock)). Algumas imagens incluídas têm procedência adicional, documentada em [`CREDITS.pt-BR.md`](CREDITS.pt-BR.md). Esses arquivos não são relicenciados como MIT.
