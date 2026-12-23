#!/usr/bin/env bash
# Capture screenshots on Hyprland (grim + swappy).
# Usage: screenshot.sh [region|window|output|full]

set -euo pipefail

mode="${1:-region}"

active_window_geometry() {
  hyprctl activewindow -j | jq -r '
    select(.address != "0x0" and (.size[0] > 0) and (.size[1] > 0))
    | "\(.at[0]),\(.at[1]) \(.size[0])x\(.size[1])"'
}

focused_output() {
  hyprctl monitors -j | jq -r '.[] | select(.focused) | .name'
}

capture_region() {
  local geom="$1"
  grim -g "$geom" - | swappy -f -
}

case "$mode" in
  region)
    geom="$(slurp)" || exit 0
    capture_region "$geom"
    ;;
  window)
    geom="$(active_window_geometry || true)"
    [[ -z "$geom" ]] && exit 0
    capture_region "$geom"
    ;;
  output)
    output="$(focused_output)"
    [[ -z "$output" ]] && exit 1
    grim -o "$output" - | swappy -f -
    ;;
  full)
    grim - | swappy -f -
    ;;
  *)
    echo "Usage: screenshot.sh [region|window|output|full]" >&2
    exit 1
    ;;
esac
