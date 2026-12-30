# Changelog

English first, then Czech. / Nejdřív anglicky, pak česky.

## v1.1.0

- **The settings come back by themselves after a restart.** After login monitor-rgb checks the monitor, turns on again whatever you had turned on, and quits. `monitor-rgb undo` stops that for the monitor, `monitor-rgb autorestore off` turns it off altogether.
- If you already have 1.0.0, turn it on with `monitor-rgb && monitor-rgb autorestore on`.
- Turning automatic updates on again no longer fails when a check is just running.

Česky:

- **Nastavení se po restartu obnoví samo.** Po přihlášení monitor-rgb zkontroluje monitor, znovu zapne to, co jste měli zapnuté, a skončí. `monitor-rgb zpet` to pro daný monitor zruší, `monitor-rgb autorestore off` to vypne úplně.
- Pokud už máte verzi 1.0.0, zapnete to přes `monitor-rgb && monitor-rgb autorestore on`.
- Opětovné zapnutí automatických aktualizací už neselže, když zrovna běží kontrola.

## v1.0.0

First release.

- Turns on full-range RGB and turns off HDR.
- Turns on smooth (HiDPI) text at the same desktop size, even on monitors where macOS Settings does not offer it.
- `monitor-rgb undo` brings back the settings from before the first run.
- Updates itself and only accepts versions signed by the same developer.

Česky:

První vydání.

- Zapne RGB s plným rozsahem barev a vypne HDR.
- Zapne hladké písmo (HiDPI) ve stejné velikosti plochy, i na monitorech, kde ho macOS v Nastavení nenabízí.
- `monitor-rgb zpet` vrátí nastavení, které bylo před prvním spuštěním.
- Aktualizuje se samo a přijme jen verzi podepsanou stejným vývojářem.
