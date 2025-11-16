# Steam Flatpak – Exportador de Accesos Directos y Iconos

Este proyecto resuelve un problema común: cuando se instala **Steam desde Flatpak**, los accesos directos de los juegos y sus iconos quedan encerrados dentro del sandbox (`~/.var/app/com.valvesoftware.Steam/`).  
Eso hace que al presionar **Super** en Linux Mint (o cualquier menú de aplicaciones), no aparezcan los juegos, salvo que se creen accesos manuales.

Con estos scripts, cada vez que reinicie el sistema:

- Se generan accesos directos “normales” en `~/.local/share/applications/`.
- Se copian los iconos a `~/.local/share/icons/`.
- El `Exec=` se corrige para que use `flatpak run com.valvesoftware.Steam …`.
- Todo queda disponible en el menú del sistema.

También se incluye un script de **deshacer** para eliminar accesos e iconos exportados.

---

## 1. Script de exportación

Cree el archivo:

```bash
mkdir -p ~/bin
nano ~/bin/steam-export-shortcuts.sh
```

Pegue este contenido:

```bash
#!/usr/bin/env bash
set -euo pipefail

STEAM_VAR="$HOME/.var/app/com.valvesoftware.Steam"
STEAM_APPS="$STEAM_VAR/data/Steam/steamapps"
ICONS_SRC="$STEAM_VAR/.local/share/icons/hicolor"
APPS_DST="$HOME/.local/share/applications"
ICONS_DST="$HOME/.local/share/icons"

mkdir -p "$APPS_DST" "$ICONS_DST"

# Recorre todos los juegos instalados (manifests)
shopt -s nullglob
for mf in "$STEAM_APPS"/appmanifest_*.acf; do
  appid="${mf##*_}"; appid="${appid%.acf}"
  name="$(grep -Po '"name"\s*"\K[^"]+' "$mf" | head -n1 || true)"
  [[ -z "${name:-}" ]] && name="Steam App $appid"

  icon_path=""
  for s in 512x512 256x256 128x128 64x64 32x32 24x24 16x16; do
    f="$ICONS_SRC/$s/apps/steam_icon_${appid}.png"
    if [[ -f "$f" ]]; then
      cp -u "$f" "$ICONS_DST/steam_icon_${appid}.png"
      icon_path="$ICONS_DST/steam_icon_${appid}.png"
      break
    fi
  done

  desktop="$APPS_DST/Steam-${appid}.desktop"
  {
    echo "[Desktop Entry]"
    echo "Name=${name}"
    echo "Comment=Play this game on Steam"
    echo "Exec=flatpak run com.valvesoftware.Steam steam://rungameid/${appid}"
    if [[ -n "$icon_path" ]]; then
      echo "Icon=$icon_path"
    else
      echo "Icon=steam"
    fi
    echo "Terminal=false"
    echo "Type=Application"
    echo "Categories=Game;"
  } > "$desktop"

  chmod +x "$desktop"
done

update-desktop-database "$APPS_DST" >/dev/null 2>&1 || true
```

Hágalo ejecutable y ejecútelo:

```bash
chmod +x ~/bin/steam-export-shortcuts.sh
~/bin/steam-export-shortcuts.sh
```

Después de esto, al presionar **Super**, debería ver los juegos con su icono.

---

## 2. Ejecución automática en cada inicio

Cree el archivo:

```bash
mkdir -p ~/.config/autostart
nano ~/.config/autostart/steam-export-shortcuts.desktop
```

Pegue el siguiente contenido:

```ini
[Desktop Entry]
Type=Application
Exec=/home/carlos/bin/steam-export-shortcuts.sh
Hidden=false
NoDisplay=false
X-GNOME-Autostart-enabled=true
Name=Steam Shortcuts Export
Comment=Export Steam Flatpak games and icons to the host menu
```

Esto asegura que cada vez que inicie sesión, los accesos se regeneren automáticamente.

---

## 3. Script de deshacer

Si quiere limpiar todo lo que el exportador generó, puede usar este script:

```bash
nano ~/bin/steam-undo-export.sh
```

Contenido:

```bash
#!/usr/bin/env bash
set -euo pipefail

echo "🔄 Eliminando accesos directos generados..."
grep -l 'steam://rungameid/' ~/.local/share/applications/*.desktop 2>/dev/null | xargs -r rm

echo "🔄 Eliminando iconos copiados..."
find ~/.local/share/icons -maxdepth 1 -type f -name 'steam_icon_*.png' -delete

echo "🔄 Eliminando autostart y script exportador..."
rm -f ~/.config/autostart/steam-export-shortcuts.desktop
rm -f ~/bin/steam-export-shortcuts.sh

echo "🔄 Refrescando base de datos de accesos..."
update-desktop-database ~/.local/share/applications/ >/dev/null 2>&1 || true

echo "✅ Limpieza completada."
```

Hágalo ejecutable:

```bash
chmod +x ~/bin/steam-undo-export.sh
```

Ejecútelo cuando quiera revertir:

```bash
~/bin/steam-undo-export.sh
```

---

## 4. Ubicación de los scripts

- Script exportador:  
  `/home/carlos/bin/steam-export-shortcuts.sh`
- Script de deshacer:  
  `/home/carlos/bin/steam-undo-export.sh`

Normalmente `~/bin` está en el PATH, por lo que puede ejecutar:

```bash
steam-export-shortcuts.sh
steam-undo-export.sh
```

directamente desde la terminal.

---

## 5. Notas finales

- Este método cubre **juegos de Steam oficiales** (con `appmanifest_*.acf`).
- Para juegos externos añadidos como “No-Steam games”, el proceso sería distinto (requiere parsear `shortcuts.vdf`).
- Los iconos se copian en resolución máxima disponible desde el sandbox a `~/.local/share/icons/`.
- Puede ajustar el script para forzar un tamaño específico si lo desea.

---
