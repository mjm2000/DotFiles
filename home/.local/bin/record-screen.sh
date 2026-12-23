#!/usr/bin/env bash
# Toggle screen recording on Hyprland (wf-recorder).
# Usage: record-screen.sh [region|full]

set -euo pipefail

PIDFILE="${XDG_RUNTIME_DIR:-/tmp}/wf-recorder.pid"
OUTFILE_FILE="${XDG_RUNTIME_DIR:-/tmp}/wf-recorder.outfile"
LOGFILE="${XDG_RUNTIME_DIR:-/tmp}/wf-recorder.log"
OUTDIR="$HOME/Videos/recordings"

notify() {
  local title="$1"
  local body="$2"
  if command -v notify-send &>/dev/null; then
    notify-send "$title" "$body"
  else
    hyprctl notify 1 4000 0 "ff2244" "$title: $body" 2>/dev/null || printf '%s: %s\n' "$title" "$body"
  fi
}

focused_output() {
  hyprctl monitors -j | jq -r '.[] | select(.focused) | .name'
}

output_for_geometry() {
  local geom="$1"
  local gx gy gw gh cx cy
  IFS=',' read -r gx gy <<< "${geom%% *}"
  IFS='x' read -r gw gh <<< "${geom#* }"
  cx=$((gx + gw / 2))
  cy=$((gy + gh / 2))
  hyprctl monitors -j | jq -r --argjson cx "$cx" --argjson cy "$cy" \
    '.[] | select($cx >= .x and $cx < (.x + .width) and $cy >= .y and $cy < (.y + .height)) | .name' | head -1
}

stop_recording() {
  local pid outfile
  pid="$(cat "$PIDFILE")"
  outfile="$(cat "$OUTFILE_FILE" 2>/dev/null || echo "$OUTDIR")"
  kill -INT "$pid" 2>/dev/null || true
  for _ in {1..50}; do
    kill -0 "$pid" 2>/dev/null || break
    sleep 0.1
  done
  kill -0 "$pid" 2>/dev/null && kill -TERM "$pid" 2>/dev/null || true
  wait "$pid" 2>/dev/null || true
  rm -f "$PIDFILE" "$OUTFILE_FILE" "$LOGFILE"
  if [[ -f "$outfile" ]]; then
    notify "Recording stopped" "$outfile"
  else
    notify "Recording stopped" "No file was written"
  fi
}

if [[ -f "$PIDFILE" ]]; then
  pid="$(cat "$PIDFILE")"
  if kill -0 "$pid" 2>/dev/null; then
    stop_recording
    exit 0
  fi
  rm -f "$PIDFILE" "$OUTFILE_FILE" "$LOGFILE"
fi

mkdir -p "$OUTDIR"
OUTFILE="$OUTDIR/rec-$(date +%Y%m%d-%H%M%S).mp4"

mode="${1:-region}"
output=""
geometry=""

if [[ "$mode" == "region" ]]; then
  geometry="$(slurp)" || exit 0
  output="$(output_for_geometry "$geometry")"
  [[ -z "$output" ]] && output="$(focused_output)"
else
  output="$(focused_output)"
fi

args=(-y -f "$OUTFILE" -o "$output" -c libx264 -C aac -r 60)
if [[ -n "$geometry" ]]; then
  args+=(-g "$geometry")
fi
if [[ "${RECORD_AUDIO:-1}" == "1" ]]; then
  args+=(-a)
fi

rm -f "$LOGFILE"
wf-recorder "${args[@]}" >"$LOGFILE" 2>&1 &
pid=$!
sleep 0.5
if ! kill -0 "$pid" 2>/dev/null; then
  err="$(tail -1 "$LOGFILE" 2>/dev/null || echo "wf-recorder failed to start")"
  rm -f "$LOGFILE"
  notify "Recording failed" "$err"
  exit 1
fi

echo "$pid" > "$PIDFILE"
echo "$OUTFILE" > "$OUTFILE_FILE"
notify "Recording" "Press shortcut again to stop → $OUTFILE"
