# dms-sysmon

A compact system monitor for [DankMaterialShell](https://github.com/AvengeMedia/DankMaterialShell): one pill in the bar, a graphs panel on right click, DMS's process manager on left click.

| Right click: panel | Left click: process manager |
|---|---|
| <img src="docs/panel.png" width="360" alt="System panel with CPU and memory graphs, disks and top processes"> | <img src="docs/process-manager.png" width="520" alt="DMS process manager"> |

## Features

- **One pill** with CPU load, CPU temperature, memory, GPU temperature and, optionally, disk usage of `/`. Digits have a fixed width, so the bar never shifts.
- **Colour thresholds:** amber and red levels per metric, set in the plugin settings. A switch turns the colours off for one fixed colour.
- **Looks:** plain text, or text with a thin fill line under each value (*Look → Bar*).
- **Panel (right click):** CPU and memory graphs, per-core load bars, disk usage and the top processes.
- **Process manager (left click):** search, User/System filters, kill, pause/continue and priority, using DMS's own manager.
- **Light:** reads DMS's `DgopService` and starts no processes. Disk and process sampling runs only while the panel is open.

## Install

```sh
git clone https://github.com/Matnazar-Matnazarov/dms-sysmon ~/.config/dms/plugins/dmsSysmon
dms ipc call plugin-scan scan && dms ipc call plugins enable dmsSysmon
```

Then add **System Monitor** to a bar in **Settings → Widgets**.

## Update and remove

```sh
git -C ~/.config/dms/plugins/dmsSysmon pull && dms ipc call plugins reload dmsSysmon
dms ipc call plugins disable dmsSysmon && rm -rf ~/.config/dms/plugins/dmsSysmon
```

## Requirements

DankMaterialShell with `DgopService` (any current release). No extra packages.

MIT © Matnazar Matnazarov
