# 🌸 QuickShell — Glassmorphism + Wallust

Shell minimalista glassmorphism per **Hyprland**, con colori dinamici da **Wallust**.

## Struttura

```
~/.config/quickshell/
├── shell.json          ← manifest QuickShell
├── shell.qml           ← entry point
└── modules/
    ├── qmldir
    ├── WallustColors.qml       ← legge ~/.cache/wallust/colors.json
    ├── GlassRect.qml           ← componente base glassmorphism
    ├── TopBar.qml              ← barra superiore
    ├── BarButton.qml
    ├── WorkspaceBar.qml        ← workspace Hyprland
    ├── ClockWidget.qml         ← orologio centrale
    ├── NowPlaying.qml          ← playerctl MPRIS
    ├── VolumeWidget.qml        ← wpctl volume
    ├── NetworkWidget.qml       ← nmcli wifi/eth
    ├── BatteryWidget.qml       ← /sys/class/power_supply
    ├── NotifButton.qml
    ├── AppLauncher.qml         ← sidebar launcher
    ├── NotificationCenter.qml
    └── NotifToast.qml
```

## Dipendenze

| Pacchetto | Scopo |
|-----------|-------|
| `quickshell` | shell framework QML |
| `playerctl` | controllo media MPRIS |
| `wireplumber` / `wpctl` | volume audio |
| `networkmanager` / `nmcli` | rete |
| `wallust` | colori dal wallpaper |
| Font: **Geist Mono** + **JetBrainsMono Nerd Font** | testo + icone |

### Arch Linux
```bash
# AUR: quickshell-git
yay -S quickshell-git playerctl wireplumber networkmanager

# Font nerd
yay -S ttf-jetbrains-mono-nerd
# Geist Mono da: https://vercel.com/font
```

## Installazione

```bash
# Backup eventuale config esistente
mv ~/.config/quickshell ~/.config/quickshell.bak 2>/dev/null

# Copia la config
cp -r /percorso/quickshell-config ~/.config/quickshell

# Avvia (Hyprland exec-once)
quickshell
```

### Aggiungere a Hyprland
```ini
# ~/.config/hypr/hyprland.conf
exec-once = quickshell
```

## Wallust Integration

Quickshell rilegge `~/.cache/wallust/colors.json` automaticamente quando il file cambia.
Aggiungi al tuo workflow wallust:

```bash
# Esempio con swww + wallust
swww img ~/wallpapers/foto.jpg
wallust run ~/wallpapers/foto.jpg
# → i colori si aggiornano in tempo reale nella shell!
```

## Keybind consigliato per il launcher

```ini
# hyprland.conf
bind = SUPER, SPACE, exec, quickshell ipc call launcher toggle
# oppure semplicemente clicca l'icona nella topbar
```

## Font fallback

Se Geist Mono non è installato, puoi cambiare `font.family` in ogni modulo con:
- `"JetBrainsMono Nerd Font"` (già richiesto per le icone)
- `"monospace"` (fallback generico)

## Personalizzazione rapida

| Vuoi cambiare… | File da modificare |
|---|---|
| Altezza barra | `shell.qml` → `height: 40` |
| Larghezza sidebar | `shell.qml` → `width: 320` |
| Blur intensity | `GlassRect.qml` → `blurRadius` |
| Trasparenza glass | `WallustColors.qml` → opacity `0.55` |
| Polling musica | `NowPlaying.qml` → `interval: 3000` |
