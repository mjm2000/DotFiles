#!/usr/bin/env bash
# Super+Z: capture a region, then pick an action via wofi menu:
#   Add to Claude | Copy to clipboard | Save

set -euo pipefail

export PATH="${HOME}/.nix-profile/bin:/run/current-system/sw/bin:${PATH}"

notify() {
  hyprctl notify "$1" 3500 0 "$2" >/dev/null 2>&1 || true
}

agent_window() {
  hyprctl clients -j | jq -r '
    .[] | select(.class == "Alacritty") | [.focusHistoryID, .pid, .address] | @tsv
  ' | sort -n | while IFS=$'\t' read -r _fid pid addr; do
    if tree_has_agent "${pid}"; then
      printf '%s\n' "${addr}"
      break
    fi
  done
}

tree_has_agent() {
  local pid="$1"
  local kids child
  [[ -r "/proc/${pid}/cmdline" ]] || return 1
  if tr '\0' ' ' <"/proc/${pid}/cmdline" | grep -q '\bclaude\b'; then
    return 0
  fi
  [[ -r "/proc/${pid}/task/${pid}/children" ]] || return 1
  kids="$(cat "/proc/${pid}/task/${pid}/children")"
  for child in ${kids}; do
    if tree_has_agent "${child}"; then
      return 0
    fi
  done
  return 1
}

monitor_for_geometry() {
  local geom="$1"
  local gx gy gw gh cx cy
  IFS=',' read -r gx gy <<< "${geom%% *}"
  IFS='x' read -r gw gh <<< "${geom#* }"
  cx=$((gx + gw / 2))
  cy=$((gy + gh / 2))
  hyprctl monitors -j | jq -r --argjson cx "$cx" --argjson cy "$cy" \
    '.[] | select($cx >= .x and $cx < (.x + .width) and $cy >= .y and $cy < (.y + .height)) | .name' | head -1
}

pop_up() {
  local addr="$1"
  local mon="$2"
  local info ws floating fullscreen pw ph

  if [[ -z "${mon}" ]]; then
    mon="$(hyprctl monitors -j | jq -r '.[] | select(.focused) | .name' | head -1)"
  fi
  info="$(hyprctl monitors -j | jq -c --arg n "${mon}" '.[] | select(.name == $n)')"
  if [[ -z "${info}" || "${info}" == "null" ]]; then
    hyprctl dispatch focuswindow "address:${addr}" >/dev/null
    return
  fi

  ws="$(jq -r '.activeWorkspace.id' <<<"${info}")"
  hyprctl dispatch movetoworkspace "${ws},address:${addr}" >/dev/null

  floating="$(hyprctl clients -j | jq -r --arg a "${addr}" '.[] | select(.address == $a) | .floating')"
  fullscreen="$(hyprctl clients -j | jq -r --arg a "${addr}" '.[] | select(.address == $a) | .fullscreen')"
  if [[ "${fullscreen}" != "0" && -n "${fullscreen}" ]]; then
    hyprctl dispatch fullscreenstate 0 0 >/dev/null
  fi
  if [[ "${floating}" != "true" ]]; then
    hyprctl dispatch togglefloating "address:${addr}" >/dev/null
  fi

  pw="$(jq -r '.width * 0.72 | floor' <<<"${info}")"
  ph="$(jq -r '(.height - .reserved[1]) * 0.8 | floor' <<<"${info}")"
  hyprctl dispatch resizewindowpixel "exact ${pw} ${ph},address:${addr}" >/dev/null
  hyprctl dispatch centerwindow 1 >/dev/null
  hyprctl dispatch alterzorder top >/dev/null
  hyprctl dispatch focuswindow "address:${addr}" >/dev/null
}

# --- capture ---
geom="$(slurp)" || exit 0
mon="$(monitor_for_geometry "${geom}")"

outdir="${HOME}/pictures/screenshots"
mkdir -p "${outdir}"
file="${outdir}/superz-$(date +%Y%m%d-%H%M%S).png"
grim -g "${geom}" "${file}"

# --- menu ---
choice="$(printf 'Add to Claude\nCopy to clipboard\nSave' \
  | wofi --dmenu --prompt 'Screenshot:' --lines 3 --width 300)" || exit 0

case "${choice}" in
  "Add to Claude")
    wl-copy --type image/png <"${file}"
    addr="$(agent_window || true)"
    if [[ -z "${addr}" ]]; then
      notify 4 "Screenshot copied. No Claude Code window to paste into."
      exit 0
    fi
    pop_up "${addr}" "${mon}"
    for _ in 1 2 3 4 5 6 7 8 9 10; do
      current="$(hyprctl activewindow -j | jq -r '.address // empty')"
      [[ "${current}" == "${addr}" ]] && break
      sleep 0.05
    done
    sleep 0.12
    if ! wtype -M ctrl v -m ctrl; then
      notify 4 "Screenshot copied. Press Ctrl+V in Claude to attach it."
      exit 0
    fi
    notify 5 "Screenshot attached in Claude. Press Enter to send."
    ;;

  "Copy to clipboard")
    wl-copy --type image/png <"${file}"
    notify 5 "Screenshot copied to clipboard."
    ;;

  "Save")
    notify 5 "Screenshot saved to ${file}"
    ;;
esac
