#!/usr/bin/env bash
# Remove o atalho/app. Use --purge para apagar também o prefixo e os dados.
set -euo pipefail

DIR="$(cd -- "$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")" && pwd)"
HOME_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/project-jade"

rm -f "${XDG_BIN_HOME:-$HOME/.local/bin}/jade"
rm -f "${XDG_DATA_HOME:-$HOME/.local/share}/applications/project-jade.desktop"
rm -rf "${XDG_CONFIG_HOME:-$HOME/.config}/jade"
command -v update-desktop-database >/dev/null 2>&1 &&
  update-desktop-database "${XDG_DATA_HOME:-$HOME/.local/share}/applications" >/dev/null 2>&1 || true

if [ "${1:-}" = "--purge" ]; then
  rm -rf "$HOME_DIR"
  printf '==> Removido (incluindo prefixo %s)\n' "$HOME_DIR"
else
  printf '==> Atalhos removidos. Prefixo mantido em %s (use %s --purge para apagar)\n' "$HOME_DIR" "$DIR/install.sh"
fi
