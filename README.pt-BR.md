# Veil (lock screen)

[English](README.md)

![Veil (lock screen) — tela de bloqueio e painel de configuração](preview.png)

Veil é uma tela de bloqueio personalizável e um painel de configurações na barra criado a partir do plugin `omarchy.lock` do Omarchy. Escolha fundos de tema, vídeo ou vendors, gerencie temas do sistema Omarchy, exiba um cartão/crachá de usuário estilizado, organize até dezesseis widgets em nove zonas e personalize a caixa de senha. A autenticação (PAM, impressão digital e `WlSessionLock`) continua idêntica à original.

- **ID do plugin:** `veil` (`2.6.0`)
- **Tipos:** `service` (tela de bloqueio) e `bar-widget` (painel de configurações)
- **Configuração:** `~/.config/omarchy/lock.json` — o único arquivo de configuração que este plugin escreve; pôsteres de vídeo ficam em cache em `~/.cache/omarchy/lock-poster`

## Requisitos

- Omarchy com o shell Quattro baseado em Quickshell e Hyprland.
- `bash`, `python3` e os helpers padrão do Omarchy no `PATH` (`omarchy`, `omarchy-shell`, `omarchy-weather-status`, `omarchy-system-stats`, `omarchy-system-wake`, `omarchy-theme-set`, `omarchy-theme-install`, `omarchy-theme-remove`).
- Opcional: `curl` e acesso à rede para Clima (`wttr.in`), Câmbio / Cripto (`api.frankfurter.dev`, `api.coinbase.com`, `api.kraken.com`) e o catálogo de temas do Omarchy (`https://omarchy.org/themes/`); `git` para instalar temas da comunidade; `QtMultimedia` e `ffmpegthumbnailer` para vídeos de intro/loop dos temas.
- Sem root, `sudo` ou `pkexec`.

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

Valide a pasta do plugin quando quiser:

```bash
omarchy plugin validate ~/.config/omarchy/plugins/veil
```

Como `manifest.json` declara `omarchy.clonedFrom: "omarchy.lock"`, as chamadas de bloqueio são roteadas para o Veil enquanto ele estiver habilitado.

## Estrutura

- [`Service.qml`](Service.qml) — serviço de bloqueio de sessão / prévia e resolvedor de fundos de vendors
- [`Panel.qml`](Panel.qml), `qml/panel/` — estrutura do widget na barra, 4 abas de configuração, FileChooser integrado e Gerenciador de Temas do Sistema
- `qml/lock/`, `qml/graphics/` — interface da tela de bloqueio (`LockView`, `UserBadge`, `VideoLayer`, `Stats`, `Zone`, widgets e gráficos)
- `js/` — valores padrão de configuração, presets e modelos de estado
- `scripts/python/` — `lockctl.py` (gravador validado da configuração), `vendors.py` (descoberta/resolvedor de vendors), `themes_catalog.py` (parser do catálogo `omarchy.org/themes/`)
- `scripts/bash/` — scripts auxiliares para estatísticas do sistema, temas, caminhos de mídia, perfil do usuário, verificações de PAM/lock e ações de tela/despertar
- `vendors/` — pacotes externos de personalização da tela de bloqueio (inclui [`vendors/dynamic-wallpaper/`](vendors/dynamic-wallpaper/README.md) e [`vendors/operating-systems/`](vendors/operating-systems/README.md))
- `i18n/` — catálogo de traduções (`en.json`, com fallback `pt-BR.json`)
- [`CREDITS.md`](CREDITS.md) — licenças e atribuições dos assets incluídos e projetos em `vendors/`

## Widget na barra (`veil`)

- **Clique esquerdo:** abre o painel de configurações (`640×720`); **clique direito:** abre a prévia da tela de bloqueio.
- **Ações no cabeçalho:** Prévia do bloqueio, Recarregar JSON, Mover ícone entre barra e gaveta da bandeja (`omarchy bar move veil tray|right`) e o **interruptor no canto direito** (`enabled`: ativa as personalizações do Veil ou volta para a tela de bloqueio padrão do Omarchy).

O painel é organizado em **4 abas**:

- **Fundo** (`backdrop`): escolha **Tema** (use o tema ativo do sistema ou qualquer tema instalado, troque/instale/remova temas do sistema via `https://omarchy.org/themes/` no **Gerenciador de Temas**, escolha **Imagem** ou **Vídeo** `intro`/`loop`, ou selecione arquivos personalizados com o **FileChooser** integrado) ou **Vendor** (projetos externos em `vendors/`), além de **Desfoque**, **Escurecimento** e **Véu**. Alternar de **Vendor** para **Tema** redefine as personalizações de `password` e `user` para o padrão, permitindo personalizá-las novamente depois.
- **Login** (`login`): prévia central compartilhada ao vivo (`UserBadge` + caixa de senha), **Senha** (estilo, tamanho, raio, borda, espaçamento interno, escala da fonte e cores) e **Usuário** (ativar, mostrar foto/nome, layout, formato/tamanho do avatar, origem da identidade, FileChooser de foto e cores). Para temas completos inspirados em sistemas operacionais, veja **Fundo → Vendors → Operating Systems**.
- **Widgets** (`widgets`): prévia ao vivo do widget + minimapa interativo de 3×3 quadrantes; clique em qualquer quadrante para ver os ícones dos widgets nele ou clique em **+** para adicionar widgets (inclusive várias instâncias do mesmo tipo, como cidades diferentes no clima, múltiplos pares de câmbio/cripto ou fusos UTC no relógio), e clique no ícone de um widget para configurar estilo visual (`text`, `card`, `gauge`, `pie`, `bar`, `bars`, `sparkline`), formato de exibição, rótulo, zona/ordem, tamanho em px/hero e cor predefinida ou hex personalizada.
- **Comportamento** (`behavior`): **Movimento e Efeitos** (animações, glint do relógio, duração do fade) e **Desligamento da Tela** (`30 s`, `1 min`, `3 min`, `5 min` ou segundos personalizados).

### Comandos IPC

```bash
omarchy-shell veil status
omarchy-shell veil location
omarchy-shell veil tab
omarchy-shell veil setTab backdrop   # backdrop | login | widgets | behavior (aliases legados suportados)
omarchy-shell veil setBool animations.enabled false
omarchy-shell veil setInt display.blankAfterSeconds 300
omarchy-shell veil setValue animations.fade '240'
omarchy-shell veil preview
```

## Temas padrão do Omarchy

Em **Fundo → Tema**, o Veil pode usar o tema ativo do sistema ou buscar papéis de parede e vídeos de forma independente em qualquer tema instalado em `/usr/share/omarchy/themes/` ou `~/.config/omarchy/themes/`. O **Gerenciador de Temas** também permite trocar o tema ativo da área de trabalho ou instalar/remover temas da comunidade via `https://omarchy.org/themes/`.

![Temas padrão do Omarchy — fundo principal dos 24 temas empacotados](screenshots/omarchy-default-themes.jpg)

`anduril-bluechip` (restrito por hardware no `omarchy-theme-list`) · `catppuccin` · `catppuccin-latte` · `ethereal` · `everforest` · `flexoki-light` · `gruvbox` · `hackerman` · `jade-horse` · `kanagawa` · `last-horizon` · `lumon` · `lupine` · `matte-black` · `miasma` · `nord` · `retro-82` · `ristretto` · `rose-pine` · `solitude` · `starship` · `tokyo-night` · `vantablack` · `white`

## Vendors (`vendor`)

Projetos externos de personalização ficam em `vendors/` e são habilitados em **Fundo → Vendor** (ou `"vendor"` em `~/.config/omarchy/lock.json`):

```json
"vendor": {
  "enabled": true,
  "id": "dynamic-wallpaper",
  "style": "firewatch",
  "hourMode": "auto",
  "manualHour": 12,
  "loopInterval": 0.5,
  "loopTransition": "fade"
}
```

### Vendor incluído: `dynamic-wallpaper`

- **Origem:** [adi1090x/dynamic-wallpaper](https://github.com/adi1090x/dynamic-wallpaper) (`@adi1090x`)
- **Documentação:** [`vendors/dynamic-wallpaper/README.md`](vendors/dynamic-wallpaper/README.md)
- **Licença:** GPL-3.0 ([`vendors/dynamic-wallpaper/LICENSE`](vendors/dynamic-wallpaper/LICENSE))

Inclui **25 pacotes por hora do dia**, cada um com 24 imagens horárias (`0`–`23`). Em `hourMode: "auto"`, o fundo atualiza automaticamente conforme a hora local enquanto bloqueado ou em prévia; `hourMode: "manual"` fixa `manualHour` (`0`–`23`); `hourMode: "loop"` alterna continuamente entre as imagens únicas do estilo a cada `loopInterval` segundos (`0.1`–`60.0`, padrão `0.5` s) com efeito `loopTransition` configurável (`"fade"`, `"zoom"`, `"slide-left"`, `"slide-up"`, `"none"`, padrão `"fade"`).

![Ciclo de 24 horas do Dynamic Wallpaper (firewatch)](screenshots/vendor-dynamic-wallpaper-cycle.jpg)

#### Todos os 25 templates do `dynamic-wallpaper`

![Dynamic Wallpaper — 25 estilos incluídos](screenshots/vendor-dynamic-wallpaper.jpg)

`aurora` · `beach` · `bitday` · `chihuahuan` · `cliffs` · `colony` · `desert` · `earth` · `exodus` · `factory` · `firewatch` · `forest` · `gradient` · `home` · `island` · `lake` · `lakeside` · `market` · `mojave` · `moon` · `mountains` · `room` · `sahara` · `street` · `tokyo`

### Vendor incluído: `operating-systems`

- **Documentação:** [`vendors/operating-systems/README.md`](vendors/operating-systems/README.md)

Inclui **12 réplicas completas de telas de login e bloqueio de SOs**, cada uma trazendo papel de parede em `1920×1080`, fonte e pesos coordenados, caixa de senha, crachá de usuário (preservando sua foto/nome personalizados) e posicionamento de widgets:

`win11` · `win10` · `win7` · `win98` · `macos` · `gnome` · `kde` · `cinnamon` · `unity` · `xfce` · `deepin` · `omarchy`

### Adicionando vendors personalizados (`vendor.json`)

Coloque uma pasta `vendors/<vendor-id>/` contendo um `vendor.json` (`schemaVersion: 1`) e clique em **Atualizar** em **Fundo → Vendor**. Cada estilo pode fornecer um `background` (`static` ou diretório `hourly`) além de presets opcionais de `widgets`, `password`, `user` e `appearance` (incluindo `fontFamily`), aplicados atomicamente via `scripts/python/lockctl.py apply-vendor <vendor-id> <style-id>`.

## Configuração do usuário (`~/.config/omarchy/lock.json`)

Alterações em `lock.json` são recarregadas na hora sem reiniciar o shell. Todas as gravações feitas pela interface passam por `scripts/python/lockctl.py` para validação.

```json
{
  "enabled": true,
  "background": {
    "source": "theme",
    "theme": "",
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
  "user": {
    "enabled": false,
    "showAvatar": true,
    "showName": true,
    "nameMode": "auto",
    "customName": "",
    "avatarPath": "",
    "layout": "above",
    "avatarShape": "circle",
    "avatarSize": 88,
    "borderWidth": 2,
    "borderColor": "",
    "background": "",
    "textColor": "",
    "fontScale": 1.0,
    "spacing": 16
  },
  "animations": { "enabled": true, "glint": true, "fade": 220 },
  "clock": { "seconds": false },
  "display": { "blankAfterSeconds": 180, "blankCustom": false },
  "currency": { "from": "USD", "to": "BRL" },
  "vendor": {
    "enabled": false,
    "id": "dynamic-wallpaper",
    "style": "firewatch",
    "hourMode": "auto",
    "manualHour": 12,
    "loopInterval": 0.5,
    "loopTransition": "fade"
  }
}
```

### Widgets e Zonas

- **Zonas:** `top-left`, `top-center`, `top-right`, `left`, `right`, `bottom-left`, `bottom-center`, `bottom-right`, `belly`.
- **Estilos:** `text` (padrão), `card`, `gauge`, `pie`, `bar`, `bars`, `sparkline` (gráficos/medidores se aplicam a widgets métricos e de histórico, fazendo fallback para `card` nos demais).

| `type` | Dado | Padrão | Observação |
|---|---|---|---|
| `clock` | Hora local | ativo | `clock.seconds` exibe segundos |
| `date` | Data curta (`pt-BR`) | ativo | — |
| `weather` | `omarchy-weather-status` | ativo | Mantém cache se falhar |
| `cpu` | `omarchy-system-stats --bar-widget` | desligado | Delta de `/proc/stat`, 2 s |
| `memory` | `omarchy-system-stats --bar-widget` | desligado | 2 s |
| `disk` | `df -P /` | desligado | 2 s |
| `battery` | UPower | desligado | Oculto quando não há bateria |
| `currency` | Frankfurter / Coinbase / Kraken | desligado | Fiat e cripto via `currency.from` / `currency.to` (ex.: `USD`/`BRL`, `BTC`/`USD`) |
| `notifications` | `omarchy-shell -q notifications count` | desligado | Apenas a contagem; nunca lê o conteúdo |
| `uptime` | `/proc/uptime` | desligado | — |
| `ip` | `ip route get 1.1.1.1` | desligado | IP local de origem |
| `hostname` | `hostname -s` | desligado | — |
| `load` | `/proc/loadavg` | desligado | Média de carga de 1 minuto |
| `diskFree` | `df -PB1 /` | desligado | Espaço livre na partição raiz |
| `memoryUsed` | `/proc/meminfo` | desligado | Usado / total em GiB |
| `network` | `/proc/net/dev` | desligado | Taxa de download / upload por segundo |

Quando `widgets` é omitido de `lock.json`, o conjunto padrão (`clock`, `date`, `weather`) é usado.

### Fundo e Vídeo

- `background.theme`: `""` usa o tema ativo do sistema; defina o slug da pasta de um tema (ex.: `"tokyo-night"`, `"catppuccin"`) para usar os papéis de parede ou vídeos de outro tema instalado, independente do tema da área de trabalho.
- `background.source`: `"theme"` (imagem estática) ou `"video"` (vídeo mudo em loop dentro da tela de bloqueio via `QtMultimedia`).
- `background.videoKind`: `"intro"` (`backgrounds/intros/`), `"loop"` (`backgrounds/loops/`) ou `"file"` (`videoPath` personalizado).
- Respeita `omarchy toggle animations` (`Style.reduceMotion`), voltando para o poster estático quando o movimento reduzido está ativo.

### Caixa de senha (`password`)

- `style`: `outline` (padrão), `filled`, `underline`, `minimal`, `pill`, `glass` em **Login → Senha** (estilos de SO aplicados pelo vendor `operating-systems` continuam suportados em `lock.json`).
- `width` `200`–`1200`, `height` `32`–`200`, `radius` `-1` (tema) ou `0`–`200` (`pill` usa `height / 2`), `borderWidth` `-1` (padrão do estilo) ou `0`–`12`, `padding` `0`–`60`, `fontScale` `0.5`–`2.0`.
- Cores (`background`, `borderColor`, `textColor`, `placeholderColor`): `""` segue o tema; aceita `#RGB`, `#RRGGBB` ou `#AARRGGBB`.

### Perfil do usuário (`user`)

- `nameMode`: `"auto"` (nome completo GECOS do sistema, com fallback para `$USER`), `"username"` ou `"custom"` (`customName`).
- `avatarPath`: `""` procura `~/.face`, `~/.face.icon` e `/var/lib/AccountsService/icons/$USER`, usando um crachá com monograma como fallback; ou escolha qualquer imagem pelo FileChooser.
- `layout`: `"above"` (empilhado), `"card"` ou `"compact"` (pílula horizontal) em **Login → Usuário** (layouts de SO aplicados pelo vendor `operating-systems` continuam suportados em `lock.json`).
- `avatarShape`: `"circle"`, `"rounded"` ou `"square"`.
- `avatarSize` `24`–`180`, `borderWidth` `0`–`8`, `fontScale` `0.6`–`2.0`, `spacing` `4`–`64`.

### Tempo para desligar a tela (`display`)

- `blankAfterSeconds`: segundos de inatividade após bloquear antes de apagar o display e o backlight do teclado (padrão `180`; `0` mantém a tela acesa). Aplica imediatamente, mesmo com a sessão bloqueada.
- Os tempos de ociosidade do sistema antes do bloqueio ficam em `~/.config/omarchy/shell.json` (`"idle": { "screensaver": 150, "lock": 300 }`).

## Testar / prévia

```bash
omarchy shell lock preview          # prévia sem travar a sessão
omarchy shell lock hidePreview
omarchy shell lock status           # exibe o estado e configPath
omarchy restart shell               # recarrega após editar QML do plugin
```

## Remover

```bash
omarchy plugin remove veil --yes
```

Remove o Veil e restaura o `omarchy.lock` original. Seu `~/.config/omarchy/lock.json` permanece intacto.

## Origem e licença

O código próprio do Veil está sob licença MIT — veja [`LICENSE`](LICENSE). Derivado do `omarchy.lock` do Omarchy (MIT, © David Heinemeier Hansson). Procedência e licenças dos assets incluídos e projetos em `vendors/` estão documentadas em [`CREDITS.md`](CREDITS.md).
