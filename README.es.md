<div align="center">

# Morado · dotfiles

Un escritorio **bspwm** morado oscuro para Linux Mint, con barras, paneles y pantalla de bloqueo hechos en PyQt5 y QML.

[English](README.md) · **Español**

<img src="assets/screenshots/desktop.jpg" alt="Escritorio con la barra lateral, las islas de arriba y las barras de música" width="100%">

| Menú | Tablero |
| :---: | :---: |
| <img src="assets/screenshots/menu.jpg" alt="Menú de aplicaciones con categorías y búsqueda"> | <img src="assets/screenshots/dashboard.jpg" alt="Calendario, clima y música"> |
| **Sesión** | **Bloqueo** |
| <img src="assets/screenshots/session.jpg" alt="Bloquear, suspender, cerrar sesión, reiniciar y apagar"> | <img src="assets/screenshots/lock.jpg" alt="Pantalla de bloqueo con reloj y contraseña"> |
| **Mosaico** | **Atajos** |
| <img src="assets/screenshots/tiling.jpg" alt="Tres terminales en mosaico"> | <img src="assets/screenshots/shortcuts.jpg" alt="Lista de atajos de teclado"> |

<a href="assets/demo.mp4"><img src="assets/demo.webp" alt="Barras, paneles, menú y tarjeta de sesión en movimiento" width="80%"></a>

[Ver el video completo](assets/demo.mp4) (38 s, sin sonido)

</div>

## Componentes

| Parte | Qué se usa | Paquete |
| --- | --- | --- |
| Sistema | Linux Mint 22.3 (X11) | |
| Gestor de ventanas | [bspwm](https://github.com/baskerville/bspwm) 0.9.10 | `bspwm` |
| Atajos | [sxhkd](https://github.com/baskerville/sxhkd) | `sxhkd` |
| Barras | Propias, en PyQt5 + QML; polybar de reserva | `bspwm`, `polybar` |
| Paneles | Propios: menú, tablero, ajustes rápidos, pantallas y sesión | `bspwm` |
| Lanzador | Menú propio; [rofi](https://github.com/davatorium/rofi) 1.7.5 de reserva | `bspwm`, `rofi` |
| Compositor | [picom](https://github.com/yshui/picom) 12.5 con animaciones; el del sistema de reserva | `picom` |
| Avisos | [dunst](https://github.com/dunst-project/dunst) | `dunst` |
| Bloqueo | [xsecurelock](https://github.com/google/xsecurelock) con diseño propio; i3lock de reserva | `bspwm` |
| Terminal | Terminal de GNOME, perfil «Morado» | `terminal/` |
| Archivos | Nemo | |
| Tema GTK | Morado, generado a partir de Mint-Y-Dark-Purple | `gtk`, `xsettingsd` |
| Letra | JetBrainsMono Nerd Font | |
| Iconos | [Dracula](https://github.com/m4thewz/dracula-icons); [Kokoro-Dark](https://github.com/UniCone-dev/Tomo-OS-Kokoro-Desktop) opcional | `icons` |
| Cursor | mornye-wuwa-cursors, 48 px (no incluido) | |
| Inicio de sesión | SDDM, tema propio (opcional) | `system/sddm/` |

## Estructura

```text
dotfiles/
├── bspwm/        gestor de ventanas, guiones, barras, paneles, bloqueo y generador del tema GTK
├── sxhkd/  picom/  polybar/  rofi/  dunst/  gtk/  xsettingsd/  icons/  notes/
├── terminal/     perfil de la Terminal de GNOME (dconf)
├── system/sddm/  inicio de sesión, se instala con sudo
├── scripts/      descargas de terceros, generador de imágenes y perfil de la terminal
├── assets/       capturas y archivos de ejemplo
├── packages.txt  dependencias de apt
└── install.sh
```

Cada carpeta de las dos primeras filas es un paquete de [GNU Stow](https://www.gnu.org/software/stow/) que reproduce la estructura de `$HOME`.

## Instalación

```bash
git clone https://github.com/KarlaPocasangre/bspwm-dotfiles-morado.git ~/dotfiles
cd ~/dotfiles
./install.sh --dry-run
```

Revisa lo que muestra. Si estás de acuerdo:

```bash
./scripts/third-party.sh
./install.sh --wallpaper ~/Imágenes/fondo.jpg
./scripts/terminal-profile.sh
```

Después cierra la sesión y elige **bspwm** al entrar.

- Los archivos que estorban se mueven a `~/.dotfiles-backup/<fecha>/`. Si falla el enlazado, vuelven a su sitio.
- Puedes repetir `install.sh` cuando quieras.
- Sin `--wallpaper` se usa un degradado liso. `--video ARCHIVO.mp4` añade un fondo animado.
- `./scripts/third-party.sh picom` compila picom 12.5, necesario solo para las animaciones.
- `sudo ./system/sddm/install.sh` instala el tema del inicio de sesión. Solo cambia el gestor con `--enable`, y `--revert` vuelve a LightDM.

### Usar Stow directamente

```bash
stow --no-folding -n -v -t ~ sxhkd rofi    # simular
stow --no-folding -t ~ sxhkd rofi          # enlazar
stow --no-folding -D -t ~ rofi             # quitar los enlaces
```

Mantén `--no-folding`: los programas guardan su estado en `~/.config/bspwm` y, sin esa opción, acabaría en el repositorio. `bspwm` necesita además las imágenes y los programas que crea `install.sh`.

### Desinstalar

```bash
./install.sh --uninstall
```

Tus archivos anteriores siguen en `~/.dotfiles-backup/`; cópialos de vuelta si los quieres.

## Atajos

| Teclas | Acción |
| --- | --- |
| `Super` + `Espacio` | Menú de aplicaciones |
| `Super` + `T` o `Enter` | Terminal |
| `Super` + `B` / `E` / `N` | Navegador / archivos / nota nueva |
| `Super` + `H` `J` `K` `L` | Mover el foco |
| `Super` + `Shift` + `H` `J` `K` `L` | Intercambiar ventanas |
| `Super` + `Alt` + `H` `J` `K` `L` | Cambiar el tamaño |
| `Super` + `F` / `S` | Pantalla completa / mosaico o flotante |
| `Super` + `W` | Cerrar la ventana |
| `Super` + `M`, `Super` + `Shift` + `M` | Ocultar la ventana, recuperarla |
| `Super` + `1`–`6` | Ir al escritorio (`Shift` envía la ventana) |
| `Super` + `Tab` / `O` | Último escritorio / otro monitor |
| `Super` + `P` | Pantallas |
| `Super` + `Shift` + `B` / `V` | Barra lateral / barras de música |
| `ImprPant`, `Shift` + `ImprPant` | Capturar una zona, toda la pantalla |
| `Super` + `X` | Bloquear |
| `Super` + `Shift` + `E` | Menú de sesión |
| `Super` + `Shift` + `R` | Recargar |
| `Super` + `F1` | Todos los atajos |

## Adaptarlo a tu equipo

- **Clima:** `~/.config/bspwm/panel/ciudad.json` (nombre, latitud y longitud). Git lo ignora. El pronóstico viene de [Open-Meteo](https://open-meteo.com/), que recibe esas coordenadas.
- **Pantallas:** las salidas son `HDMI-1` y `eDP-1`. Para otras, crea `~/.config/bspwm/local.sh` con, por ejemplo, `EXT=DP-1; LAP=eDP-1`. El inicio de sesión usa `system/sddm/login-pantallas`.
- **Teclado:** latinoamericano, en `bspwm/.config/bspwm/scripts/arranque`.
- **Aplicaciones:** Brave, Claude y Spotify se eligen en `sxhkd/.config/sxhkd/sxhkdrc`.
- **Cargador:** se usa `ADP1` para quitar el fondo animado con batería. Busca el tuyo en `/sys/class/power_supply/`.

## Créditos

Dracula Icons, Kokoro, Nerd Fonts, picom, Bibata y Mint-Y son de sus autores: se descargan o se usan desde el sistema, no se redistribuyen aquí. Los fondos de las capturas son arte de *Wuthering Waves* (Kuro Games); no se incluyen ni los cubre la licencia.

## Licencia

[MIT](LICENSE). Cubre el código de este repositorio, no las piezas de terceros mencionadas arriba.
