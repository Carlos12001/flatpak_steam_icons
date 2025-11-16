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

