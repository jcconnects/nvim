#!/bin/sh
#
# Symlink nvim config to ~/.config/nvim

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
CONFIG_DIR="$HOME/.config/nvim"

# Already linked: no-op, so `dot` can re-run this safely.
[ "$(readlink "$CONFIG_DIR")" = "$SCRIPT_DIR" ] && exit 0

mkdir -p "$HOME/.config"

# Back up a real config; a stale symlink holds nothing and is just replaced.
[ -e "$CONFIG_DIR" ] && [ ! -L "$CONFIG_DIR" ] && mv "$CONFIG_DIR" "$CONFIG_DIR.backup.$(date +%Y%m%d%H%M%S)"

# -n: replace an existing link instead of creating one inside the dir it points to.
ln -sfn "$SCRIPT_DIR" "$CONFIG_DIR" && echo "✓ Linked nvim config"
