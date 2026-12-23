#!/usr/bin/env bash
# Deploy these dotfiles. Every file under home/ is symlinked to the same path in $HOME.
set -euo pipefail

REPO="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
SRC="$REPO/home"
STAMP="$(date +%Y%m%d-%H%M%S)"
BACKUP="$HOME/.dotfiles-backup/$STAMP"

usage() {
    cat <<'U'
Usage: ./deploy.sh [command]

  link          Symlink everything in home/ into $HOME (default). Files already
                there are moved to ~/.dotfiles-backup/<date>/ first.
  status        Show what link would change. Changes nothing.
  add <file>    Start tracking a file from $HOME: move it here and link it back.
  nixos         Install nixos/*.nix to /etc/nixos and rebuild (asks for sudo).
U
}

files() { (cd "$SRC" && find . -type f -printf '%P\n' | sort); }
linked() { [ -L "$HOME/$1" ] && [ "$(readlink -f "$HOME/$1")" = "$SRC/$1" ]; }

# First run on a machine whose alias file still has keys in it: keep them in
# ~/.config/shell/secrets, which is never committed.
save_secrets() {
    local old="$HOME/.config/shell/alias" new="$HOME/.config/shell/secrets"
    [ -f "$old" ] && [ ! -L "$old" ] && [ ! -e "$new" ] || return 0
    local keys
    keys="$(grep -E '^export [A-Z0-9_]*(KEY|TOKEN|SECRET|PASSWORD)[A-Z0-9_]*=' "$old" | tr -d '\r' || true)"
    [ -n "$keys" ] || return 0
    (umask 077; printf '%s\n' "$keys" > "$new")
    echo "saved   API keys to ~/.config/shell/secrets"
}

link() {
    save_secrets
    local f n=0
    while IFS= read -r f; do
        linked "$f" && continue
        if [ -e "$HOME/$f" ] || [ -L "$HOME/$f" ]; then
            mkdir -p "$BACKUP/$(dirname "$f")"
            mv "$HOME/$f" "$BACKUP/$f"
        fi
        mkdir -p "$HOME/$(dirname "$f")"
        ln -s "$SRC/$f" "$HOME/$f"
        echo "linked  $f"
        n=$((n + 1))
    done < <(files)
    echo "$n linked, $(files | wc -l) tracked."
    [ ! -d "$BACKUP" ] || echo "Old files are in $BACKUP"
}

status() {
    local f
    while IFS= read -r f; do
        if linked "$f"; then echo "ok       $f"
        elif [ ! -e "$HOME/$f" ]; then echo "missing  $f"
        elif cmp -s "$HOME/$f" "$SRC/$f"; then echo "same     $f (not linked)"
        else echo "differs  $f"; fi
    done < <(files)
}

add() {
    local abs rel
    [ -n "${1:-}" ] || { usage; exit 1; }
    abs="$(realpath -s "$1")"; rel="${abs#"$HOME"/}"
    [ "$rel" != "$abs" ] && [ -f "$abs" ] && [ ! -L "$abs" ] || { echo "Not a regular file in \$HOME: $1" >&2; exit 1; }
    [ ! -e "$SRC/$rel" ] || { echo "Already tracked: $rel" >&2; exit 1; }
    mkdir -p "$SRC/$(dirname "$rel")"
    mv "$abs" "$SRC/$rel"
    ln -s "$SRC/$rel" "$abs"
    echo "Tracking $rel. Check it for passwords before you commit."
}

nixos() {
    local f
    [ -f /etc/nixos/hardware-configuration.nix ] || { echo "No /etc/nixos/hardware-configuration.nix. Run nixos-generate-config first." >&2; exit 1; }
    if ! sudo nix-channel --list | grep -q '^home-manager '; then
        sudo nix-channel --add https://github.com/nix-community/home-manager/archive/release-25.11.tar.gz home-manager
        sudo nix-channel --update home-manager
    fi
    for f in configuration.nix home.nix; do
        if [ -f "/etc/nixos/$f" ] && ! cmp -s "$REPO/nixos/$f" "/etc/nixos/$f"; then
            sudo cp -p "/etc/nixos/$f" "/etc/nixos/$f.$STAMP.bak"
        fi
        sudo cp "$REPO/nixos/$f" "/etc/nixos/$f"
    done
    sudo nixos-rebuild switch
}

case "${1:-link}" in
    link) link ;;
    status) status ;;
    add) add "${2:-}" ;;
    nixos) nixos ;;
    *) usage; [ "$1" = help ] || [ "$1" = -h ] || [ "$1" = --help ] ;;
esac
