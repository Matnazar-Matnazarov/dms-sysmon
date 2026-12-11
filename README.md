# dms-sysmon

A compact system monitor for [DankMaterialShell](https://github.com/AvengeMedia/DankMaterialShell).

- **One pill:** CPU load, CPU temperature, memory and GPU temperature, in fixed-width digits so the bar never shifts.
- **Colour thresholds:** amber and red levels per metric, set in the plugin settings.
- **Panel:** 2-minute CPU/temperature and memory graphs, per-core load bars, disk usage and the top processes.
- **Light:** reads DMS's own `DgopService`; it starts no processes. Disk and process sampling runs only while the panel is open.
- Right click opens the DMS task manager.

## Install

```sh
git clone https://github.com/Matnazar-Matnazarov/dms-sysmon ~/.config/dms/plugins/dmsSysmon
dms ipc call plugin-scan scan && dms ipc call plugins enable dmsSysmon
```

Then add **System Monitor** to a bar in Settings → Widgets.

MIT © Matnazar Matnazarov
