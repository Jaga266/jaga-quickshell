# Repository Guidelines

## Project Structure & Module Organization

`shell.qml` is the Quickshell entry point. Reusable QML components live in `modules/`; QML auto-imports this directory, so no hand-written `qmldir` is required. Important modules include:

- `TopBar.qml`, `WorkspaceBar.qml`, and `DashboardButton.qml` for bar interaction.
- `Dashboard.qml` for Dashboard, Media, Workspaces, Performance, and Settings pages.
- `MediaPanel.qml` for the active MPRIS player card.
- `AppLauncherButton.qml` and `AppLauncher.qml` for the centered application launcher.
- `ClipboardButton.qml` and `ClipboardLauncher.qml` for the `cliphist` clipboard picker.
- `ThemeLauncher.qml` for the Quickshell replacement of the Rofi theme selector.
- `SettingsLauncher.qml` for the standalone categorized settings window (`SUPER+,`).
- `PowerMenu.qml` for session actions; never execute an action during visual validation.
- `CommandCenter.qml` for the `SUPER+Escape` hub that opens the other overlay menus.
- `Dock.qml` for the lazy bottom application dock, including dynamic neighbor spacing and desktop-entry launching.
- `CitySelector.qml` for the shared editable weather-location combo box used by both Settings surfaces.
- `BarActionButton.qml` for movable bar shortcuts backed by stable overlay controllers. Optional keys `themes`, `power`, and `menu` open ThemeLauncher, PowerMenu, and CommandCenter. The power action uses `powerIcon: true`, which draws a centered Canvas symbol instead of relying on uneven font metrics. Layout chips show both a drag grip and a module-specific Nerd Font icon from `BarLayoutEditor.icons`; keep their icon text on `FiraCode Nerd Font Mono`.
- `BarLayoutEditor.qml` owns drag-and-drop placement, the computed “Non utilizzati” module tray, and three persistent global-settings profiles. Dropping into the unused tray calls `BarSettings.removeBarItem()`; dragging its chips back into a zone calls the normal `moveBarItem()`. Every chip records `dragStartX/Y` and resets `dropAccepted=false` on press; valid DropAreas set it true. After `Drag.drop()`, an unaccepted/cancelled drag restores both coordinates with `Qt.callLater()`—do not rely on the unreliable `Drag.drop()` return value or `forceLayout()`.
- `BarSettings.qml` for persistent user-facing settings.
- `Colors.qml` for the live Wallust palette.

Treat `old/` as read-only reference material. `colors.json` is generated externally; never edit it manually.

## Architecture Notes

The bar and dashboard share one tall `PanelWindow` per monitor. Only the bar area reserves screen space; a dynamic `Region` mask makes the dashboard overlay interactive without intercepting clicks elsewhere. Do not recreate the dashboard as a separate `PopupWindow` or `PanelWindow`: two blurred layer surfaces sample each other when Hyprland `xray` is disabled. Dashboard geometry follows its bar zone: left uses a top-right connector, center uses both connectors, and right uses a top-left connector.

Hyprland layer namespaces are `shell:bar:primary` and `shell:bar:extra`. Dashboard geometry, its negative top-left corner, and the input mask must use the same `dashboardCornerRadius` value.

The centered `App` button opens a modal overlay named `shell:launcher:primary` or `shell:launcher:extra`. Applications come from `DesktopEntries.applications.values` and launch through `DesktopEntry.execute()`. Keep keyboard focus exclusive while open so arrows, Enter, and Escape work.
The launcher exposes IPC targets `launcherPrimary` and `launcherExtra`; for example: `qs ipc -c ~/.config/quickshell call launcherPrimary toggle`.
The clipboard picker mirrors the launcher UI, reads `cliphist list`, and restores an entry through `cliphist decode ID | wl-copy`. Its IPC targets are `clipboardPrimary` and `clipboardExtra`.
The theme picker reads `themes.ini`, uses cached wallpaper previews, and invokes the existing theme manager. It is available both as the Dashboard `Themes` tab and through IPC targets `themePrimary`/`themeExtra`.
The external settings window edits the shared `BarSettings` instance live through IPC targets `settingsPrimary`/`settingsExtra`; controls must remain synchronized with the Dashboard Settings tab. Keep Slider mechanics and delegates native on both surfaces; theme them through `palette.accent`, `palette.highlight`, and `palette.button`, since custom background/handle geometry breaks their interaction and endpoint behavior. Apply the same accent roles to native Switch controls.

The host Qt Controls style may still render native Slider/Switch indicators with its system blue even when those palette roles are set. This is a style-engine limitation, not a stale `Colors` binding. Do not replace controls with `Basic.Slider` or custom `background`/`handle` delegates without explicit approval: both approaches were tried and rejected because preserving the existing interaction and appearance takes priority. Keep matching option sets and bindings in `SettingsLauncher.qml` and the Dashboard Settings page when touching controls.

`CommandCenter.qml` and `PowerMenu.qml` use a full `accent` background for the selected/hovered entry and switch its icon, title, description, and chevron to `base` for reliable contrast across themes. `DockAppSelector.qml` vertically centers every icon and text child inside its fixed-height application row.
The dock is instantiated once per monitor and uses layer namespaces `shell:dock:primary`/`shell:dock:extra`. Its ordered applications come from the comma-separated `dockItems` setting; `DockAppSelector.qml` edits that list through a searchable two-column grid. In auto-hide mode, desktop-entry resolution and icon delegates are lazy: `applications` stays empty until `evoked`, then unloads after the staggered collapse. `panelExpanded` is distinct from `evoked`. On a cold open, set `evoked` first and defer `panelExpanded` by one frame (`firstOpenTimer`), otherwise lazy delegates skip their entrance animation. `panelBackground` is transparent and fixed at bottom offset 0. When the pointer is over the panel but no delegate, keep it expanded but reset `currentIndex=-1`. Only the hovered icon scales; influence adds half-strength width to adjacent delegates and never alters height. Reserve `maximumSpacingExpansion` to avoid clipping. Dock motion uses cubic easing without bounce. Dock `IconImage` does not expose `sourceSize` directly: request the high-resolution hover raster through `backer.sourceSize`, with smooth filtering and mipmapping. `activationArea`, `dockRow`, and `panelBackground` are combined in the input mask.

## Run, Validate, and Debug

```sh
qs -c ~/.config/quickshell
pkill -x qs
qs log -c ~/.config/quickshell
hyprctl layers
hyprctl -j configerrors
```

QML edits auto-reload. Changes to top-level `PanelWindow` geometry may require a clean `pkill -x qs` and restart. Avoid `pkill -f`, which can kill the invoking shell. There is no automated test suite; validation consists of a clean configuration load, checking logs, and exercising both monitors, dashboard animation, normal click, and Shift-click pinning.

Use IPC to open overlays safely during visual checks, then capture the whole compositor with `grim /tmp/<name>.png`. Useful calls include `menuPrimary open`, `powerPrimary open`, `settingsPrimary open`, `settingsPrimary widgets`, and `settingsPrimary dock`; do not assume arbitrary section names are IPC functions. Opening `PowerMenu` for a screenshot is safe, but never click or keyboard-activate an action. A visual change is not validated by a clean log alone—inspect the screenshot at original resolution for optical centering, contrast, clipping, and one-pixel seams.

`qs log` includes messages from earlier reloads. Judge the latest `Reloading configuration...` / `Configuration Loaded` block rather than treating every historical warning as newly introduced. `Could not load icon "hwloc"` is a known missing desktop-icon warning and is unrelated to QML loading.

## Coding Style & QML Conventions

Use four-space indentation, descriptive camelCase properties, and component names in PascalCase. Prefer reactive bindings over timers, except for external data polling. In `RowLayout`/`ColumnLayout`, size children with `implicitWidth`, `implicitHeight`, and `Layout.*`, not plain `width` alone.

Font glyphs are not necessarily optically centered even when `Text.AlignHCenter` and `Text.AlignVCenter` are used. Use the established Canvas power symbol for the bar; use explicit Nerd Font families for private-use glyphs. In fixed-height application rows, center every `IconImage` and `Text` child vertically rather than relying on the Row baseline. For repeated menu rows, verify that every title and description begins at the same x-coordinate; different glyph metrics must not be allowed to change the content-column position.

Selected and hovered cards must be readable under arbitrary Wallust palettes. The established menu pattern is an `accent` card with `base` foreground; apply it consistently to the icon, title, description, and trailing chevron. Avoid leaving subdued `subtext` or alpha-accent icons on a selected accent background.

Use `.values` for Quickshell object models. Resolve app icons with `DesktopEntries.heuristicLookup()`. `lastIpcObject.class` requires periodic `Hyprland.refreshToplevels()`; the dashboard refreshes it every second. With low-level Lua dispatch enabled, focus workspaces using:

```qml
Hyprland.dispatch("hl.dsp.focus({ workspace = " + id + " })")
```

## Data, Settings, and Safety

Performance data comes from `/proc/stat`, `/proc/meminfo`, and `findmnt`; polling runs only on the Performance page. Weather uses `curl` against `wttr.in/<encoded weatherLocation>` and refreshes immediately when the persisted location changes. `CitySelector.qml` offers common suggestions but remains editable for arbitrary locations. Uptime uses `/proc/uptime`. Dashboard placement comes exclusively from the three bar layout lists—do not restore the removed `dashboardOnLeft` setting. Add every new user-adjustable option to `BarSettings.qml`, both Settings surfaces, global preset keys, and `resetDefaults()`.

## Commits & Pull Requests

No repository-specific commit convention is established. Use short imperative subjects such as `fix media progress refresh`. Pull requests should describe behavior changes, list manual checks, and include screenshots for visual modifications.
