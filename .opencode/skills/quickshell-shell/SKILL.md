# Quickshell Shell Editing

Skill for working on the Jagashell Quickshell configuration in this repository. Use when modifying, debugging, or extending any QML component, bar widget, panel, launcher, the dock, the notification system, IPC targets, or persisted settings. Also use when explaining how this shell is built.

## Project overview

Quickshell (Qt6/QML) desktop shell for Hyprland, with Wallust-generated palette. Entry point is `shell.qml`; reusable components live in `modules/`, which QML auto-imports (no `qmldir` needed). `old/` is read-only reference material. `colors.json` is generated externally — never edit it manually.

Everything is instantiated once per monitor via a `Variants` inside `shell.qml`; monitors expose their own `PanelWindow` (bar+dashboard), dock, and OSD. Monitor-independent surfaces (launchers, settings, command center, notifications, emoji) use `PopupScreenSelector` with `fallbackMonitorIndex` to pick the monitor.

## Architecture map

- **One tall `PanelWindow` per monitor** hosts both the bar and the dashboard. Only the bar area reserves screen space (`exclusiveZone`); a dynamic `Region` mask makes the dashboard overlay interactive without intercepting clicks elsewhere. **Never** recreate the dashboard as a separate PopupWindow/PanelWindow — two blurred layer surfaces sample each other when Hyprland `xray` is disabled. Dashboard geometry, its negative top-left corner, and the input mask must all use the same `dashboardCornerRadius`.
- **Integrated bar panels**: `DashboardButton`, `AppLauncherButton`, `BarMenuButton`, `Bluetooth`, `Audio`, `Notifications` open their panel *inside* the same bar `PanelWindow` via a `LazyLoader` parented to `barWindow.contentItem`. The button exposes `isOpen`, `panelItem`, `panelPosition`, and includes the panel in the bar's input `mask` and corner-radius expressions. Only standalone overlays (`AppLauncher`, `CommandCenter`, `PowerMenu`, `SettingsLauncher`, `ThemeLauncher`, `ClipboardLauncher`, `EmojiLauncher`, `BluetoothPanel`/`AudioPanel` as popups, `NotificationDrawer`/`NotificationPopups`) are real `PopupWindow`s.
- **IPC**: every controllable surface is reachable via `qs ipc -c ~/.config/quickshell call <target> <method>`. Targets follow the `namePrimary`/`nameExtra` convention (bar zones). Implement methods `open/close/toggle` on the component; gate them through `LazyOverlayController.qml` when the component should be created lazily. List targets in `shell.qml`'s `IpcHandler` (`Ipc` = `qml:/Quickshell/Ipc.qml`).
- **Bar layout**: three comma-separated settings `barLeftItems`, `barCenterItems`, `barRightItems` drive the movable widgets. `TopBar.qml` maps each key to a component via `componentFor`, reads `barXPosition`/`barYPosition`/`barHeight`/`barAtBottom`/`barBackgroundOpacity`. `BarLayoutEditor.qml` owns drag-and-drop placement, the "Non utilizzati" tray, and three persistent global presets; its chips must keep icons on `FiraCode Nerd Font Mono`.
- **Dock**: per-monitor `PanelWindow` with namespaces `shell:dock:primary`/`shell:dock:extra`. Ordered apps come from the `dockItems` comma-separated setting; `DockAppSelector.qml` edits the list. Lazy desktop-entry resolution: `applications` stays empty until `evoked`, then unloads after the staggered collapse. `panelExpanded` is distinct from `evoked`; on a cold open set `evoked` first and defer `panelExpanded` by one frame (`firstOpenTimer`) so entrance animations run.
- **Notifications**: `NotificationService.qml` implements the DBus `org.freedesktop.Notifications` interface (created in `shell.qml`). It publishes signals consumed by the drawer (`NotificationDrawer.qml`) and popup stack (`NotificationPopups.qml`). Both live in the `notification` dock area by default and are usable as standalone popup panels.
- **OSD**: `Osd.qml` is a transient per-monitor overlay; it reads `wpctl get-volume @DEFAULT_AUDIO_SINK@` and `brightnessctl max/get`, then shows the pure-visual `OsdBar.qml` (Nerd Font icon + level + label) centered with fade/scale-in, auto-hiding after 1.5 s. IPC targets `osdPrimary`/`osdExtra` with methods `volume`, `brightness`, `close`.
- **CommandCenter** (`SUPER+Escape`): modal hub opening the other menus (`CommandCenter.qml`). The bar `menu` widget uses the integrated `CommandBarMenu.qml` instead (see gotchas).

## Conventions

- Four-space indentation, camelCase properties, PascalCase component names. Size layout children with `implicitWidth`/`implicitHeight`/`Layout.*`, never plain `width` alone (a fixed `width` inside a RowLayout is ignored → zero-width, unclickable button).
- Use `.values` for Quickshell object models (`Hyprland.workspaces.values`, `DesktopEntries.applications.values`). Resolve icons with `DesktopEntries.heuristicLookup()`.
- Prefer reactive bindings over timers, except for external data polling.
- Focus workspaces (low-level Lua dispatch) with:
  `Hyprland.dispatch("hl.dsp.focus({ workspace = " + id + " })")`
- `lastIpcObject.class` needs periodic `Hyprland.refreshToplevels()` (the dashboard refreshes every second).

## Palette and styling rules

Use the shared live `Colors.qml` palette (single instance in `shell.qml` passed as `colors`). Keep every interactive control in the Dashboard visual language:
- `colors.glass` resting surface, `colors.glassHover` quiet hover, invert to `colors.text` background + `colors.base` foreground for explicit hover/active.
- `colors.surface1` only for selected states/secondary emphasis; `colors.accent` for titles, indicators, borders, focused states.
- Reuse persisted radii (`dashboardCornerRadius`, `dashboardCardRadius`) instead of hard-coding new geometry.
- Hover states must be visible, reversible, and animated with a short `ColorAnimation` (~100–150 ms); keep hit areas larger than small glyphs.
- Never introduce ad-hoc navy/black colors; everything must stay readable under arbitrary Wallust palettes.
- Selected/hovered menu rows: `accent` card + `base` foreground applied to icon, title, description, and chevron together (see `CommandCenter.qml`). Repeated rows must share the same content-column x.
- Center `IconImage` and `Text` children vertically in fixed-height rows; never rely on Row baselines.
- Glyphs are not optically centered even with AlignHCenter/AlignVCenter — use the Canvas power symbol for the bar (`powerIcon: true`), explicit Nerd Font families for private-use glyphs.

## Common edit workflows

### Add a bar widget
1. Create the button component in `modules/` (follow `DashboardButton.qml`/`AppLauncherButton.qml` as templates: `required property var colors/settings/barWindow`, `implicitWidth/Height`, hover Rectangle, MouseArea with `forceActiveFocus`).
2. Register it in `TopBar.qml` `componentFor` (include the `bar` toggle masking case) and in `BarLayoutEditor.qml` `labels`, `allItems`, and `icons`.
3. Add a persisted on/off toggling or position settings in `BarSettings.qml`, both Settings surfaces (Dashboard Settings tab + `SettingsLauncher.qml`), global preset keys, and `resetDefaults()`.
4. If it shows a panel in the bar, expose `panelOpen`/`panelItem`/`panelPosition` from `TopBar.qml`, add the item to the per-monitor `PanelWindow.mask` with `Intersection.Combine`, and include it in every bar corner-radius expression.
5. Validate on both monitors and with Shift-click pinning.

### Add or edit a persisted setting
- Edit `BarSettings.qml` (QtCore.Settings on `bar-settings.ini` in the state dir), both Settings surfaces (Dashboard Settings tab + SettingsLauncher.qml), global preset keys, and `resetDefaults()`.
- Note the settings object persists on a **500 ms write-batching timer**. Listings changed via string rewrites (e.g. dock items) need an explicit immediate persist: call `settings.persistDockItems()` after `settings.dockItems = ...` or the change can be lost when the shell is killed within the batch window. Follow that pattern for any field you must save instantly.
- Add every new user-adjustable option to both Settings surfaces to keep them in sync. Keep Slider/Switch mechanics native; theme via `palette.accent`, `palette.highlight`, `palette.button`. Do not replace with `Basic.Slider` or custom background/handle delegates (tried and rejected).

### Add a launcher / standalone overlay
1. Create a `Scope`-based component exposing `opened`, `open()`, `close()`, `toggle()`, and a `closeAnimationFinished`-style signal if it needs to signal the controller.
2. Wrap it in a `LazyOverlayController` (`sourceComponent`, then methods `open/close/toggle`) and expose the controller through `shell.qml`'s `IpcHandler` with a `namePrimary`/`nameExtra` target per bar zone.
3. Gate overlays on bar visibility for the primary surface if they're tied to it.

### Edit the dock
- Tweak `Dock.qml` (per-monitor instance). Remember: `panelExpanded` vs `evoked`; `firstOpenTimer` defers `panelExpanded` by one frame on cold open; keep panel expanded but reset `currentIndex=-1` when pointer is over the panel without a delegate; reserve `maximumSpacingExpansion`; cubic easing, no bounce; request hover raster via `backer.sourceSize` (IconImage has no `sourceSize`); combine `activationArea` + `dockRow` + `panelBackground` in the input mask.
- `DockAppSelector.qml` edits `dockItems`; vertically center icons/text in the fixed-height rows.

### Add IPC for an existing surface
Implement `open/close/toggle` and register the target in `shell.qml` `IpcHandler`. Test with `qs ipc -c ~/.config/quickshell call <target> open`. Useful targets during validation: `menuPrimary open`, `powerPrimary open`, `settingsPrimary open`, `settingsPrimary widgets`, `settingsPrimary dock`.

## Validation and debugging

```sh
qs -c ~/.config/quickshell          # run
pkill -x qs                         # restart (avoid pkill -f: kills the invoking shell)
qs log -c ~/.config/quickshell      # logs
hyprctl layers                      # inspect layer surfaces
hyprctl -j configerrors             # compositor-side errors
```

- QML edits auto-reload. Changes to top-level `PanelWindow` geometry may require a clean `pkill -x qs` and restart.
- `qs log` includes messages from earlier reloads: judge the latest `Reloading configuration...` / `Configuration Loaded` block, not every historical warning. `Could not load icon "hwloc"` is a known missing desktop-icon warning.
- There is no automated test suite. Validation = clean config load + logs + exercising both monitors, dashboard animation, normal click, and Shift-click pinning.
- For visual checks open overlays via IPC, then capture the whole compositor with `grim /tmp/<name>.png`. Inspect at original resolution for optical centering, contrast, clipping, and one-pixel seams. A clean log alone does not validate a visual change.
- Opening `PowerMenu` for a screenshot is safe, but never click or keyboard-activate an action during validation.

## Gotchas (learned the hard way)

- **Bar hide/show**: the bar windows stay mapped and full-size always. Hiding sets `exclusionMode`/`exclusiveZone`/mask to inert, keeps the QML tree mounted, fades the bar to transparent. Never toggle the window's own `visible` (leaves a stale frame after re-show), never hide the whole content wrapper, never collapse `implicitHeight` to 0 (flash of black panel on re-expand). Gate dashboard/Bluetooth overlays on the shared visibility state.
- **Integrated panels belong in the bar surface**, not as PopupWindows — only standalone launchers are PopupWindows.
- **Settings persistence is write-batched (500 ms)**: use an explicit immediate-persist pattern (like `persistDockItems()`) for string-list rewrites.
- **`CommandBarMenu.qml`** is an `Item`, not a PopupWindow, loaded by `BarMenuButton`'s loader into `barWindow.contentItem`, positioned with `y: settings.barAtBottom ? 0 : settings.barHeight` and zone-derived x/width. It slides with `Translate`, and must emit `targetRequested` **before** `closeAnimationFinished` (the latter unloads the Loader, dropping the action). Its background uses the same `ShapePath` connector geometry as `Dashboard.qml`.
- The dashboard connector/corner radius (`dashboardCornerRadius`) is coupled across: dashboard geometry, negative top-left corner, input mask, and `BarMenuButton`/integrated panel background.
- Dashboard placement comes exclusively from the three bar layout lists — never restore the removed `dashboardOnLeft` setting.
