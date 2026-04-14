#!/bin/sh
#
# Symlink nvim config to ~/.config/nvim

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
CONFIG_DIR="$HOME/.config/nvim"

mkdir -p "$HOME/.config"

[ -e "$CONFIG_DIR" ] && mv "$CONFIG_DIR" "$CONFIG_DIR.backup"

ln -s "$SCRIPT_DIR" "$CONFIG_DIR"
echo "✓ Linked nvim config"

