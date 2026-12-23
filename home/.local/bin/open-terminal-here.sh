#
# Try to read working dir from current terminal context
term_pid=$(hyprctl activewindow -j | jq -r '.pid')

pid=$(pgrep -P $term_pid)

# Fallback to home if we can't resolve it
dir=$(readlink "/proc/$pid/cwd" 2>/dev/null || echo "$HOME")

# Launch new terminal in that directory
alacritty --working-directory "$dir" &
