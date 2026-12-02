#!/usr/bin/env bash
# Constroi um AppImage autocontido do Project Jade MMO.
#
# O AppImage embute: Wine portatil (64-bit), DXVK, o launcher e o jogo.
# Nada e instalado no sistema; o prefixo Wine e criado no primeiro uso em
# ~/.local/share/project-jade-appimage/prefix.
#
# Uso:
#   ./build-appimage.sh                 # usa ~/Músicas/v0.48 (AppImage completo)
#   JADE_GAME_DIR=/caminho/do/jogo ./build-appimage.sh
#   JADE_SKIP_GAME=1 ./build-appimage.sh   # so launcher (procura o jogo no PC)
#   UPDATE_INFO='gh-releases-zsync|dono|repo|latest|Project_Jade_MMO-*-x86_64.AppImage.zsync' \
#     ./build-appimage.sh               # embute auto-update (gera .zsync)
#   ARCH=x86_64 ./build-appimage.sh
set -euo pipefail

HERE="$(cd -- "$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")" && pwd)"
SRC="$(dirname -- "$HERE")"
ARCH="${ARCH:-x86_64}"
WINE_VER="${WINE_VER:-11.23}"
DXVK_VER="${DXVK_VER:-3.2}"
WINE_DIR="$HERE/wine-$WINE_VER-amd64"
APP="$HERE/AppDir"

log()  { printf '==> %s\n' "$*"; }
warn() { printf 'aviso: %s\n' "$*" >&2; }
die()  { printf 'erro: %s\n' "$*" >&2; exit 1; }

# ------------------------------------------------------------------ jogo
SKIP_GAME="${JADE_SKIP_GAME:-0}"
if [ "$SKIP_GAME" = 1 ]; then
  VERSION="${VERSION:-$(git -C "$SRC" describe --tags --abbrev=0 2>/dev/null || echo launcher)}"
  OUT="$HERE/Project_Jade_MMO-launcher-${VERSION}-${ARCH}.AppImage"
  log "jogo:   nao embutido (JADE_SKIP_GAME=1)"
else
  GAME_DIR="${JADE_GAME_DIR:-}"
  if [ -z "$GAME_DIR" ]; then
    for d in "$HOME/Músicas/v0.48" "$HOME/Musicas/v0.48" "$HOME/Music/v0.48" \
             "$HOME/Downloads/v0.48" "$HOME/.wine/drive_c/Project Jade/Game"; do
      if [ -f "$d/Project Jade MMO.exe" ]; then GAME_DIR="$d"; break; fi
    done
  fi
  [ -n "$GAME_DIR" ] && [ -f "$GAME_DIR/Project Jade MMO.exe" ] \
    || die "jogo nao encontrado. Use: JADE_GAME_DIR=/caminho/do/jogo $0"
  VERSION="$(tr -d '[:space:]' < "$GAME_DIR/version.txt" 2>/dev/null || true)"
  [ -n "$VERSION" ] || VERSION="$(basename -- "$GAME_DIR")"
  OUT="$HERE/Project_Jade_MMO-${VERSION}-${ARCH}.AppImage"
  log "jogo:   $GAME_DIR ($VERSION)"
fi

# --------------------------------------------------------- dependencias
cd "$HERE"
[ -x ./appimagetool ] || { log "baixando appimagetool"; curl -sL -o appimagetool \
  "https://github.com/AppImage/appimagetool/releases/download/continuous/appimagetool-${ARCH}.AppImage"; chmod +x appimagetool; }
[ -f ./runtime-x86_64 ] || { log "baixando runtime do AppImage"; curl -sL -o runtime-x86_64 \
  "https://github.com/AppImage/type2-runtime/releases/download/continuous/runtime-x86_64"; }
if [ ! -d "$WINE_DIR" ]; then
  [ -f "./wine.tar.xz" ] || { log "baixando Wine $WINE_VER"; \
    curl -sL -o wine.tar.xz "https://github.com/Kron4ek/Wine-Builds/releases/download/${WINE_VER}/wine-${WINE_VER}-amd64.tar.xz"; }
  log "extraindo Wine"
  tar xf wine.tar.xz
fi
[ -d "$WINE_DIR" ] || die "Wine portatil nao encontrado em $WINE_DIR"

# ----------------------------------------------------------------- AppDir
log "montando AppDir"
rm -rf "$APP"
mkdir -p "$APP/usr/bin" \
         "$APP/usr/lib/wine/bin" \
         "$APP/usr/lib/wine/lib/wine" \
         "$APP/usr/lib/wine/share/wine" \
         "$APP/usr/share/jade/dxvk" \
         "$APP/usr/share/jade/tools" \
         "$APP/usr/share/jade/game" \
         "$APP/usr/share/applications" \
         "$APP/usr/share/icons/hicolor/512x512/apps"

# Wine 64-bit (sem i386/include/man: o jogo e x86-64)
cp -a "$WINE_DIR/bin/." "$APP/usr/lib/wine/bin/"
cp -a "$WINE_DIR/lib/wine/x86_64-windows" "$WINE_DIR/lib/wine/x86_64-unix" \
      "$APP/usr/lib/wine/lib/wine/"
cp -a "$WINE_DIR/share/wine/." "$APP/usr/lib/wine/share/wine/"
log "wine:   $(du -sh "$APP/usr/lib/wine" | cut -f1)"

# DXVK (D3D11 -> Vulkan); baixa na primeira vez se nao estiver no repo
if [ ! -f "$SRC/dxvk/d3d11.dll" ]; then
  log "baixando DXVK $DXVK_VER"
  tmpd="$(mktemp -d)"
  curl -sL -o "$tmpd/dxvk.tar.gz" \
    "https://github.com/doitsujin/dxvk/releases/download/v${DXVK_VER}/dxvk-${DXVK_VER}.tar.gz" \
    || die "falha ao baixar DXVK"
  tar xzf "$tmpd/dxvk.tar.gz" -C "$tmpd" || die "falha ao extrair DXVK"
  mkdir -p "$SRC/dxvk"
  cp -f "$tmpd/dxvk-${DXVK_VER}/x64/"*.dll "$SRC/dxvk/"
  rm -rf "$tmpd"
fi
cp -f "$SRC/dxvk"/*.dll "$APP/usr/share/jade/dxvk/" \
  || die "DXVK ausente em $SRC/dxvk"
log "dxvk:   $(du -sh "$APP/usr/share/jade/dxvk" | cut -f1)"

# Ferramentas do updater nativo: curl estatico (HTTPS) e 7-Zip (RAR5).
# Ficam em $SRC/tools para nao serem baixadas a cada build.
TOOLS="$SRC/tools"
mkdir -p "$TOOLS"
if [ ! -x "$TOOLS/7zz" ]; then
  log "baixando 7-Zip (extrator RAR)"
  tmpd="$(mktemp -d)"
  curl -sL -o "$tmpd/7z.tar.xz" "${SEVENZIP_URL:-https://www.7-zip.org/a/7z2501-linux-x64.tar.xz}" \
    || die "falha ao baixar 7-Zip"
  tar xf "$tmpd/7z.tar.xz" -C "$tmpd" || die "falha ao extrair 7-Zip"
  install -m 0755 "$tmpd/7zz" "$TOOLS/7zz"
  rm -rf "$tmpd"
fi
if [ ! -x "$TOOLS/curl" ]; then
  log "baixando curl estatico"
  tmpd="$(mktemp -d)"
  curl -sL -o "$tmpd/curl.tar.xz" \
    "${CURL_URL:-https://github.com/stunnel/static-curl/releases/download/8.23.0-1/curl-linux-x86_64-musl-8.23.0-1.tar.xz}" \
    || die "falha ao baixar curl"
  tar xf "$tmpd/curl.tar.xz" -C "$tmpd" || die "falha ao extrair curl"
  install -m 0755 "$tmpd/curl" "$TOOLS/curl"
  rm -rf "$tmpd"
fi
install -m 0755 "$TOOLS/7zz" "$APP/usr/share/jade/tools/7zz"
install -m 0755 "$TOOLS/curl" "$APP/usr/share/jade/tools/curl"
log "tools:  $(du -sh "$APP/usr/share/jade/tools" | cut -f1)"

# Jogo (a pasta toda, menos lixo de build)
if [ "$SKIP_GAME" != 1 ]; then
  cp -a "$GAME_DIR/." "$APP/usr/share/jade/game/"
  rm -rf "$APP/usr/share/jade/game/__pycache__" "$APP/usr/share/jade/game/otimizador_backups"
  log "jogo:   $(du -sh "$APP/usr/share/jade/game" | cut -f1)"
else
  rmdir "$APP/usr/share/jade/game" 2>/dev/null || true
fi

# Launcher + documentacao
install -m 0755 "$SRC/jade" "$APP/usr/bin/jade"
install -m 0644 "$SRC/LEIA-ME.md" "$APP/usr/share/jade/LEIA-ME.md"
install -m 0644 "$SRC/icon.png" "$APP/usr/share/jade/icon.png"

# Launcher oficial .NET (opcional; JADE_BUNDLE_LAUNCHER=1). O update nativo
# nao depende dele, mas quem quiser a UI oficial pode embutir.
if [ "${JADE_BUNDLE_LAUNCHER:-0}" = 1 ]; then
  LSRC="${JADE_LAUNCHER_DIR:-}"
  if [ -z "$LSRC" ]; then
    for d in "/run/media/${USER:-$(id -un)}/Steam/Project Jade/Launcher/current" \
             "$HOME/.wine/drive_c/Project Jade/Launcher/current"; do
      [ -f "$d/JadeLauncher.exe" ] && { LSRC="$d"; break; }
    done
  fi
  [ -n "$LSRC" ] && [ -f "$LSRC/JadeLauncher.exe" ] \
    || die "launcher oficial nao encontrado (defina JADE_LAUNCHER_DIR)"
  mkdir -p "$APP/usr/share/jade/launcher/current"
  cp -a "$LSRC/." "$APP/usr/share/jade/launcher/current/"
  log "launcher: $(du -sh "$APP/usr/share/jade/launcher" | cut -f1)"
fi

# Icones (raiz + tema)
install -m 0644 "$SRC/icon.png" "$APP/project-jade.png"
install -m 0644 "$SRC/icon.png" "$APP/.DirIcon"
install -m 0644 "$SRC/icon.png" "$APP/usr/share/icons/hicolor/512x512/apps/project-jade.png"

# Desktop entry de integracao
cat > "$APP/usr/share/applications/project-jade.desktop" <<'EOF'
[Desktop Entry]
Type=Application
Version=1.0
Name=Project Jade MMO
GenericName=MMORPG
Comment=MMORPG dark fantasy (Wine + DXVK)
Exec=jade
Icon=project-jade
Terminal=false
Categories=Game;RolePlaying;
Keywords=jade;mmo;rpg;
StartupNotify=true
StartupWMClass=Project Jade MMO.exe
EOF

# Sempre um .desktop na raiz do AppDir (exigencia do appimagetool)
cp "$APP/usr/share/applications/project-jade.desktop" "$APP/project-jade.desktop"

# --------------------------------------------------------------- AppRun
cat > "$APP/AppRun" <<'EOF'
#!/usr/bin/env bash
# AppRun do Project Jade MMO (AppImage)
set -u
HERE="$(cd -- "$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")" && pwd)"
export APPDIR="$HERE"
export JADE_APPIMAGE=1
# Prefixo/config proprios do AppImage (nao mexem na instalacao normal).
: "${JADE_HOME:=${XDG_DATA_HOME:-$HOME/.local/share}/project-jade-appimage}"
: "${JADE_CONFIG_DIR:=${XDG_CONFIG_HOME:-$HOME/.config}/jade-appimage}"
export JADE_HOME JADE_CONFIG_DIR

case "${1:-}" in
  play|setup|doctor|diag|import-settings|update|launcher|uninstall|help|-h|--help)
    exec "$HERE/usr/bin/jade" "$@" ;;
  --doctor|--diag)     shift; exec "$HERE/usr/bin/jade" doctor "$@" ;;
  --setup)             shift; exec "$HERE/usr/bin/jade" setup "$@" ;;
  --update)            shift; exec "$HERE/usr/bin/jade" update "$@" ;;
  --launcher)          shift; exec "$HERE/usr/bin/jade" launcher "$@" ;;
  --uninstall)         shift; exec "$HERE/usr/bin/jade" uninstall "$@" ;;
  --import-settings)   shift; exec "$HERE/usr/bin/jade" import-settings "$@" ;;
  *)
    exec "$HERE/usr/bin/jade" play "$@" ;;
esac
EOF
chmod 0755 "$APP/AppRun"

# --------------------------------------------------------------- AppImage
log "gerando AppImage (compressao zstd, pode demorar alguns minutos)"
rm -f "$OUT" "$OUT.zsync"
UPDATE_ARGS=()
if [ -n "${UPDATE_INFO:-}" ]; then
  UPDATE_ARGS+=(--updateinformation "$UPDATE_INFO")
  command -v zsyncmake >/dev/null 2>&1 \
    || warn "zsyncmake ausente: o AppImage tera update info, mas sem arquivo .zsync"
fi
PATH="$HOME/.local/bin:$PATH" ARCH="$ARCH" APPIMAGE_EXTRACT_AND_RUN=1 ./appimagetool \
  --runtime-file ./runtime-x86_64 \
  --comp zstd --mksquashfs-opt -Xcompression-level --mksquashfs-opt 6 \
  --no-appstream \
  "${UPDATE_ARGS[@]}" \
  "$APP" "$OUT"

chmod +x "$OUT"
log "pronto: $OUT ($(du -h "$OUT" | cut -f1))"
[ -f "$OUT.zsync" ] && log "zsync:  $OUT.zsync ($(du -h "$OUT.zsync" | cut -f1))"
