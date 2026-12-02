#!/usr/bin/env bash
# Instala o Project Jade como aplicativo Linux (atalho no menu + comando `jade`).
set -euo pipefail

DIR="$(cd -- "$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")" && pwd)"
BIN_DIR="${XDG_BIN_HOME:-$HOME/.local/bin}"
APPS_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/applications"

printf '==> Instalando a partir de %s\n' "$DIR"
chmod +x "$DIR/jade"

mkdir -p "$BIN_DIR" "$APPS_DIR"
ln -sf "$DIR/jade" "$BIN_DIR/jade"

mkdir -p "$DIR/dxvk"
if [ ! -f "$DIR/dxvk/d3d11.dll" ] && [ -d "$DIR/build/dxvk-3.2/x64" ]; then
  cp -f "$DIR/build/dxvk-3.2/x64"/*.dll "$DIR/dxvk"/
fi
[ -f "$DIR/dxvk/d3d11.dll" ] || printf 'aviso: dxvk/ vazio — rode "jade setup" depois de baixar o DXVK\n' >&2

sed "s|@APP_DIR@|$DIR|g" "$DIR/jade.desktop.in" > "$APPS_DIR/project-jade.desktop"
chmod 644 "$APPS_DIR/project-jade.desktop"
command -v update-desktop-database >/dev/null 2>&1 && update-desktop-database "$APPS_DIR" >/dev/null 2>&1 || true

"$DIR/jade" setup || true

cat <<EOF

Pronto.

  Comando:  jade play
  Menu:     "Project Jade MMO" (Categoria Jogos)
  Prefixo:  ${XDG_DATA_HOME:-$HOME/.local/share}/project-jade
  Config:   ${XDG_CONFIG_HOME:-$HOME/.config}/jade/config
  Logs:     ${XDG_DATA_HOME:-$HOME/.local/share}/project-jade/logs/player.log

Dica: "jade doctor" mostra Wine, DXVK, GPU e o caminho do jogo.
      "jade import-settings" traz as preferências do prefixo ~/.wine.
EOF
