#!/usr/bin/env sh
# Install pdf-remove-text on macOS or Linux, for the current user (no sudo).
#
#   ./install.sh              install or upgrade
#   ./install.sh --uninstall  remove it
#
# It creates a private Python environment in ~/.local/share/pdf-remove-text and a
# `pdf-remove-text` command in ~/.local/bin. Override with PREFIX_DIR / BIN_DIR.
set -eu

HERE=$(cd "$(dirname "$0")" && pwd)
PREFIX_DIR=${PREFIX_DIR:-"$HOME/.local/share/pdf-remove-text"}
BIN_DIR=${BIN_DIR:-"$HOME/.local/bin"}
CMD="$BIN_DIR/pdf-remove-text"

if [ "${1:-}" = "--uninstall" ]; then
  rm -rf "$PREFIX_DIR" "$CMD"
  echo "Removed $PREFIX_DIR and $CMD"
  exit 0
fi

PY=""
for c in python3 python; do
  if command -v "$c" >/dev/null 2>&1 && "$c" -c 'import sys; sys.exit(sys.version_info < (3, 9))' 2>/dev/null; then
    PY=$c; break
  fi
done
if [ -z "$PY" ]; then
  echo "Python 3.9 or newer is needed." >&2
  echo "  macOS:  brew install python   (or https://www.python.org/downloads/)" >&2
  echo "  Linux:  sudo apt install python3 python3-venv   (or your distribution's equivalent)" >&2
  exit 1
fi

echo "Using $($PY --version) at $(command -v "$PY")"
mkdir -p "$PREFIX_DIR" "$BIN_DIR"
if ! "$PY" -m venv "$PREFIX_DIR/venv" 2>/dev/null; then
  echo "Could not create a Python virtual environment." >&2
  echo "  On Debian/Ubuntu: sudo apt install python3-venv" >&2
  exit 1
fi
"$PREFIX_DIR/venv/bin/python" -m pip install --quiet --upgrade pip
"$PREFIX_DIR/venv/bin/python" -m pip install --quiet -r "$HERE/requirements.txt"
cp "$HERE/pdf_remove_text.py" "$PREFIX_DIR/"

cat > "$CMD" <<EOF
#!/bin/sh
exec "$PREFIX_DIR/venv/bin/python" -W ignore "$PREFIX_DIR/pdf_remove_text.py" "\$@"
EOF
chmod +x "$CMD"

"$CMD" --help >/dev/null
echo "Installed: $CMD"

case ":$PATH:" in
  *":$BIN_DIR:"*) echo "Ready: run  pdf-remove-text --help" ;;
  *)
    rc="$HOME/.profile"
    case "${SHELL:-}" in */zsh) rc="$HOME/.zshrc" ;; */bash) rc="$HOME/.bashrc" ;; esac
    echo "$BIN_DIR is not on your PATH. Add it with:"
    echo "  echo 'export PATH=\"$BIN_DIR:\$PATH\"' >> $rc && . $rc"
    ;;
esac
