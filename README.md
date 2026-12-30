<p align="center">
  <b>English</b> · <a href="README.cs.md">Čeština</a>
</p>

<h1 align="center">monitor-rgb</h1>

<p align="center">
  <b>Bought a good monitor, plugged it into your Mac, and it looks washed out with ugly text?</b><br>
  It is probably not the monitor. This fixes it with one command.
</p>

<p align="center">
  <a href="https://github.com/Thominho/monitor-rgb/releases/latest"><img src="https://img.shields.io/github/v/release/Thominho/monitor-rgb?label=release&color=0a84ff" alt="Latest release"></a>
  <img src="https://img.shields.io/badge/Mac-Apple%20silicon-555?logo=apple&logoColor=white" alt="Mac with Apple silicon">
  <img src="https://img.shields.io/badge/sudo-never-34c759" alt="Never needs sudo">
  <img src="https://img.shields.io/badge/background%20app-none-34c759" alt="Nothing runs in the background">
  <a href="LICENSE"><img src="https://img.shields.io/github/license/Thominho/monitor-rgb?color=555" alt="MIT license"></a>
  <a href="https://github.com/Thominho/monitor-rgb/stargazers"><img src="https://img.shields.io/github/stars/Thominho/monitor-rgb?style=social" alt="GitHub stars"></a>
</p>

<p align="center">
  <img src="assets/before-after.png" alt="Before: gray blacks and washed-out colors. After: black is black, colors are full and text is smoother." width="840">
</p>
<p align="center"><sub>Text rendered by macOS, enlarged 6×. The colors on the left show what a monitor does when it reads limited range as full.</sub></p>

## Fix it

```bash
curl -fsSL https://raw.githubusercontent.com/Thominho/monitor-rgb/main/install.sh | bash
```

```bash
monitor-rgb
```

Done. The monitor blinks once, and if a restart ever loses the setting, it comes back by itself after you log in. Don't like it? `monitor-rgb undo` brings back what you had.

## What is actually wrong

Your Mac and your monitor agree on a signal by themselves. When they pick badly, **Settings does not tell you**:

| What you see | What is going on | What monitor-rgb does |
|---|---|---|
| Blacks are gray, colors washed out | the Mac sends **limited range** color (YCbCr) | switches to **full-range RGB** |
| Everything looks dull and colored text has blurry edges | **HDR** is on and color goes out at half the precision (4:2:2) | **turns HDR off** |
| Text is rough, yet gorgeous on the MacBook | macOS draws text on 1440p monitors **without HiDPI** and does not offer it in Settings | turns on the **hidden HiDPI mode** at the same desktop size |

The last one is the best part: the mode **is already in the system**, macOS just does not show it. No virtual display, no background app.

## Commands

| Command | What it does |
|---|---|
| `monitor-rgb` | turns on both, colors and smooth text |
| `monitor-rgb color` | colors only |
| `monitor-rgb text` | smooth text only |
| `monitor-rgb status` | shows what really goes to the monitor, changes nothing |
| `monitor-rgb undo` | brings back the settings from before the first run |
| `monitor-rgb update` | downloads a new version |
| `monitor-rgb autoupdate off` | turns automatic updates off |
| `monitor-rgb autorestore off` | stops restoring the settings after login |

It speaks English or Czech, depending on your system language.

## Is it safe?

- **It only picks modes that macOS itself lists for your monitor.** Nothing is made up, and every change is checked afterwards.
- **No sudo, no system modifications, no tracking.** It goes online only to look for updates on GitHub: once a day it starts for a moment, checks for a new version and quits. After login it checks the monitor and quits as well.
- **Signed with an Apple Developer ID certificate.** Both the installer and the updater refuse a file that was not signed by the same developer.
- **One readable file:** [`monitor-rgb.swift`](monitor-rgb.swift).

## FAQ

<details>
<summary><b>Will text be as sharp as on a MacBook?</b></summary>

No. A MacBook has over 250 pixels per inch, a 32" 1440p monitor about 93, and software cannot add pixels. Text will be smoother and more even, though, because it is drawn at twice the resolution and scaled down.
</details>

<details>
<summary><b>Does it slow the Mac down?</b></summary>

Colors, no. Smooth text means the GPU draws four times as many pixels, for example 5120 × 2880 instead of 2560 × 1440. That is fine for everyday work on an M1 Pro. For games you can turn it off with `monitor-rgb undo`.
</details>

<details>
<summary><b>Shadow detail disappeared after switching</b></summary>

The monitor still expects limited range. In its own menu, set the HDMI range (HDMI/RGB Range, Black Level) to Auto or Full.
</details>

<details>
<summary><b>It turns HDR off. What if I want HDR?</b></summary>

Then monitor-rgb is not for you. HDR and smooth text do not go together, the smooth mode on the tested monitor has no HDR at all. `monitor-rgb undo` brings back what you had.
</details>

<details>
<summary><b>Why not BetterDisplay?</b></summary>

[BetterDisplay](https://betterdisplay.pro) is great and does far more. Its flexible HiDPI scaling is [part of the paid Pro version](https://betterdisplay.pro/guide/licensing/free-and-pro-features/), though. monitor-rgb does just two things, for free, with one command.
</details>

<details>
<summary><b>What has it been tested on?</b></summary>

One setup so far: MacBook Pro M1 Pro, macOS 26.6.2, MSI MAG 325QF monitor (2560 × 1440, 144 Hz, HDMI). It uses undocumented macOS functions, so a big system update may break it. **Does it work for you elsewhere, or not? [Let me know](https://github.com/Thominho/monitor-rgb/issues/new) and include the output of `monitor-rgb status`.**
</details>

<details>
<summary><b>How do I uninstall it?</b></summary>

```bash
monitor-rgb undo; monitor-rgb autoupdate off; monitor-rgb autorestore off; rm ~/.local/bin/monitor-rgb
rm -r ~/Library/Application\ Support/monitor-rgb
```
</details>

<details>
<summary><b>I want to run it without installing</b></summary>

You need Xcode or the Command Line Tools:

```bash
git clone https://github.com/Thominho/monitor-rgb.git && ./monitor-rgb/monitor-rgb.swift
```
</details>

---

<p align="center">
  <b>Did it help? Leave a ⭐ so the next person about to return a perfectly good monitor can find it.</b>
</p>

<p align="center"><sub><a href="CHANGELOG.md">Changelog</a> · <a href="LICENSE">MIT license</a></sub></p>
