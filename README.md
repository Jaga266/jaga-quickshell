# Jagashell

Barra superiore, dashboard, dock e menu di sistema per **Quickshell** + **Hyprland**, con temi basati sulla palette live di [Wallust](https://github.com/explosion-mental/wallust).

## Caratteristiche

- **Barra multi-monitor** con workspace, tray, clock e scorciatoie personalizzabili.
- **Dashboard** integrata nella barra (non una finestra separata) con pagine:
  - Home e media MPRIS
  - Workspaces
  - Performance (CPU, memoria, disco, uptime)
  - Impostazioni
- **Dock** in basso, lazy-loading delle icone, auto-hide e layout a grandezza variabile.
- **App Launcher** centrale, **Clipboard picker** (cliphist) e **Theme picker**.
- **Comando App Center** (`SUPER+Esc`) che raccoglie gli altri menu.
- **Power menu** e **Settings Launcher** separato (`SUPER+,`).
- **Bar Layout Editor** con drag-and-drop e profili persistenti.
- Colori generati da Wallust `colors.json`, motivo per cui l'intera shell si adatta allo sfondo.

## Struttura

| Componente | Funzione |
| --- | --- |
| `shell.qml` | Entry point, istanza barre/dock per ogni monitor |
| `modules/TopBar.qml` | Barra principale |
| `modules/Dashboard.qml` | Dashboard e relative pagine |
| `modules/Dock.qml` | Dock inferiore |
| `modules/CommandCenter.qml` | Hub `SUPER+Esc` |
| `modules/AppLauncher.qml` | Launcher applicazioni centrale |
| `modules/ClipboardLauncher.qml` | Selettore clipboard (cliphist) |
| `modules/ThemeLauncher.qml` | Selettore temi (via `themes.ini`) |
| `modules/SettingsLauncher.qml` | Impostazioni standalone (`SUPER+,`) |
| `modules/PowerMenu.qml` | Azioni della sessione |
| `modules/BarSettings.qml` | Impostazioni persistenti |
| `modules/Colors.qml` | Palette Wallust condivisa |

I componenti riutilizzabili vivono in `modules/`, importati automaticamente da QML (nessun `qmldir` manuale richiesto).

## Requisiti

- Quickshell
- Hyprland
- Wallust (per generare `colors.json`)
- [cliphist](https://github.com/sentriz/cliphist) (per il clipboard picker)
- `curl` (per il meteo in `wttr.in`)

## Avvio

```sh
qs -c ~/.config/quickshell
```

## Utilizzo

La configurazione usa layer namespace di Hyprland come `shell:bar:primary` e `shell:bar:extra`. Gli overlay possono essere aperti via IPC, ad esempio:

```sh
qs ipc -c ~/.config/quickshell call menuPrimary open
qs ipc -c ~/.config/quickshell call settingsPrimary open
qs ipc -c ~/.config/quickshell call bluetoothWindowPrimary open
qs ipc -c ~/.config/quickshell call audioPrimary open
```

Il pulsante Bluetooth continua ad aprire il pannello rapido nella barra; la finestra indipendente è disponibile dal Command Center oppure tramite `bluetoothWindowPrimary` / `bluetoothWindowExtra`.
Il modulo `audio` può essere aggiunto alla barra dal layout e apre il pannello audio; la finestra indipendente usa `audioPrimary` / `audioExtra`.

## Debug

```sh
qs log -c ~/.config/quickshell   # log
hyprctl layers                   # layer attivi
hyprctl -j configerrors          # errori di config
```

> **Nota:** `colors.json` è generato esternamente e non dovrebbe essere modificato a mano.
