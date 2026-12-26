<div align="center">

# Morado · dotfiles

A dark purple **bspwm** desktop for Linux Mint, with bars, panels and lock screen written in PyQt5 and QML.

**English** · [Español](README.es.md)

<img src="assets/screenshots/desktop.jpg" alt="Desktop with the side bar, the top islands and the music bars" width="100%">

| App menu | Dashboard |
| :---: | :---: |
| <img src="assets/screenshots/menu.jpg" alt="App menu with categories and search"> | <img src="assets/screenshots/dashboard.jpg" alt="Calendar, weather and music"> |
| **Session** | **Lock screen** |
| <img src="assets/screenshots/session.jpg" alt="Lock, suspend, log out, restart and shut down"> | <img src="assets/screenshots/lock.jpg" alt="Lock screen with clock and password box"> |
| **Tiling** | **Shortcuts** |
| <img src="assets/screenshots/tiling.jpg" alt="Three terminals in tiles"> | <img src="assets/screenshots/shortcuts.jpg" alt="List of keyboard shortcuts"> |

<a href="assets/demo.mp4"><img src="assets/demo.webp" alt="Bars, panels, app menu and session card in motion" width="80%"></a>

[Watch the full video](assets/demo.mp4) (38 s, no sound)

</div>

## Components

| Part | What is used | Package |
| --- | --- | --- |
| OS | Linux Mint 22.3 (X11) | |
| Window manager | [bspwm](https://github.com/baskerville/bspwm) 0.9.10 | `bspwm` |
| Shortcuts | [sxhkd](https://github.com/baskerville/sxhkd) | `sxhkd` |
| Bars | Own bars in PyQt5 + QML; polybar as fallback | `bspwm`, `polybar` |
| Panels | Own: app menu, dashboard, quick settings, displays, session | `bspwm` |
| Launcher | Own app menu; [rofi](https://github.com/davatorium/rofi) 1.7.5 as fallback | `bspwm`, `rofi` |
| Compositor | [picom](https://github.com/yshui/picom) 12.5 with animations; the packaged one as fallback | `picom` |
| Notifications | [dunst](https://github.com/dunst-project/dunst) | `dunst` |
| Lock screen | [xsecurelock](https://github.com/google/xsecurelock) with own design; i3lock as fallback | `bspwm` |
| Terminal | GNOME Terminal, "Morado" profile | `terminal/` |
| Files | Nemo | |
| GTK theme | Morado, generated from Mint-Y-Dark-Purple | `gtk`, `xsettingsd` |
| Font | JetBrainsMono Nerd Font | |
| Icons | [Dracula](https://github.com/m4thewz/dracula-icons); [Kokoro-Dark](https://github.com/UniCone-dev/Tomo-OS-Kokoro-Desktop) optional | `icons` |
| Cursor | mornye-wuwa-cursors, 48 px (not included) | |
| Login | SDDM, own theme (optional) | `system/sddm/` |

The interface is in Spanish.

## Layout

```text
dotfiles/
├── bspwm/        window manager, scripts, bars, panels, lock screen, GTK theme generator
├── sxhkd/  picom/  polybar/  rofi/  dunst/  gtk/  xsettingsd/  icons/  notes/
├── terminal/     GNOME Terminal profile (dconf)
├── system/sddm/  login screen, installed with sudo
├── scripts/      third-party downloads, image generator, terminal profile
├── assets/       screenshots and example files
├── packages.txt  apt dependencies
└── install.sh
```

Each folder in the first two rows is a [GNU Stow](https://www.gnu.org/software/stow/) package that mirrors `$HOME`.

## Install

```bash
git clone https://github.com/KarlaPocasangre/bspwm-dotfiles-morado.git ~/dotfiles
cd ~/dotfiles
./install.sh --dry-run
```

Read the output. If you agree with it:

```bash
./scripts/third-party.sh
./install.sh --wallpaper ~/Pictures/wallpaper.jpg
./scripts/terminal-profile.sh
```

Then log out and choose **bspwm** on the login screen.

- Files that are in the way are moved to `~/.dotfiles-backup/<date>/`. If linking fails, they are put back.
- You can run `install.sh` again at any time.
- Without `--wallpaper`, a plain gradient is used. `--video FILE.mp4` adds an animated wallpaper.
- `./scripts/third-party.sh picom` compiles picom 12.5, needed only for the animations.
- `sudo ./system/sddm/install.sh` installs the login theme. It changes the login manager only with `--enable`, and `--revert` goes back to LightDM.

### Using Stow directly

```bash
stow --no-folding -n -v -t ~ sxhkd rofi    # simulate
stow --no-folding -t ~ sxhkd rofi          # link
stow --no-folding -D -t ~ rofi             # unlink
```

Keep `--no-folding`: programs write their state in `~/.config/bspwm`, and it would otherwise end up in the repository. `bspwm` also needs the images and helpers that `install.sh` creates.

### Uninstall

```bash
./install.sh --uninstall
```

Your earlier files stay in `~/.dotfiles-backup/`; copy them back if you want them.

## Shortcuts

| Keys | Action |
| --- | --- |
| `Super` + `Space` | App menu |
| `Super` + `T` or `Enter` | Terminal |
| `Super` + `B` / `E` / `N` | Browser / files / new note |
| `Super` + `H` `J` `K` `L` | Move focus |
| `Super` + `Shift` + `H` `J` `K` `L` | Swap windows |
| `Super` + `Alt` + `H` `J` `K` `L` | Resize |
| `Super` + `F` / `S` | Full screen / tiled or floating |
| `Super` + `W` | Close window |
| `Super` + `M`, `Super` + `Shift` + `M` | Hide window, bring it back |
| `Super` + `1`–`6` | Go to desktop (`Shift` sends the window) |
| `Super` + `Tab` / `O` | Last desktop / other monitor |
| `Super` + `P` | Displays |
| `Super` + `Shift` + `B` / `V` | Side bar / music bars |
| `Print`, `Shift` + `Print` | Capture an area, the whole screen |
| `Super` + `X` | Lock |
| `Super` + `Shift` + `E` | Session menu |
| `Super` + `Shift` + `R` | Reload |
| `Super` + `F1` | All shortcuts |

## Adapting it to your computer

- **Weather:** `~/.config/bspwm/panel/ciudad.json` (name, latitude, longitude). It is ignored by git. The forecast comes from [Open-Meteo](https://open-meteo.com/), which receives those coordinates.
- **Displays:** the outputs are `HDMI-1` and `eDP-1`. For others, create `~/.config/bspwm/local.sh` with, for example, `EXT=DP-1; LAP=eDP-1`. The login screen uses `system/sddm/login-pantallas`.
- **Keyboard:** Latin American layout, set in `bspwm/.config/bspwm/scripts/arranque`.
- **Applications:** Brave, Claude and Spotify are set in `sxhkd/.config/sxhkd/sxhkdrc`.
- **Charger:** `ADP1` is used to stop the animated wallpaper on battery. Look for yours in `/sys/class/power_supply/`.

## Credits

Dracula Icons, Kokoro, Nerd Fonts, picom, Bibata and Mint-Y belong to their authors and are downloaded or used from the system, not redistributed here. The wallpapers in the screenshots are art of *Wuthering Waves* (Kuro Games); they are not included and not covered by the license.

## License

[MIT](LICENSE). It covers the code in this repository, not the third-party pieces listed above.
