#!/bin/bash

# Script to monitor Alacritty windows and update their titles with current working directory
# This works by monitoring the shell's current directory and ensuring titles are updated

# Function to get the current working directory of a shell process
get_shell_cwd() {
    local term_pid="$1"
    
    # Find the shell process (zsh, bash, etc.)
    local shell_pid=$(pgrep -P "$term_pid" -f -E "(zsh|bash|fish|sh)" | head -1)
    
    if [ -z "$shell_pid" ]; then
        # Try to get from terminal's own cwd
        shell_pid="$term_pid"
    fi
    
    if [ -n "$shell_pid" ]; then
        # Get current working directory from /proc
        local cwd=$(readlink -f "/proc/${shell_pid}/cwd" 2>/dev/null)
        if [ -n "$cwd" ] && [ -d "$cwd" ]; then
            echo "$cwd"
            return 0
        fi
    fi
    
    return 1
}

# Function to check if ranger or nvim is running
has_special_process() {
    local term_pid="$1"
    
    # Check for ranger or nvim as child processes
    if pgrep -P "$term_pid" -x ranger >/dev/null 2>&1 || \
       pgrep -P "$term_pid" -x nvim >/dev/null 2>&1 || \
       pgrep -P "$term_pid" -x vim >/dev/null 2>&1; then
        return 0
    fi
    
    return 1
}

# Function to send title update to terminal via its controlling TTY
send_title_update() {
    local term_pid="$1"
    local title="$2"
    
    # Try to find the terminal's TTY
    local tty=$(ps -p "$term_pid" -o tty= 2>/dev/null | xargs)
    
    if [ -n "$tty" ] && [ "$tty" != "?" ]; then
        # Send escape sequence to the terminal's TTY
        printf '\033]0;%s\007' "$title" > "/dev/$tty" 2>/dev/null
    fi
    
    # Also try sending to all file descriptors (less reliable but might work)
    # This is a workaround since we can't directly inject into the terminal's stdin
}

# Function to monitor and log directory changes
monitor_and_log() {
    local state_file="/tmp/alacritty-pwd-state.txt"
    touch "$state_file"
    
    while true; do
        # Get all Alacritty windows
        local alacritty_windows=$(hyprctl clients -j 2>/dev/null | jq -r '.[] | select(.class == "Alacritty") | "\(.address)|\(.title)|\(.pid)"' 2>/dev/null)
        
        # Process each Alacritty window
        echo "$alacritty_windows" | while IFS='|' read -r address title pid; do
            if [ -z "$address" ] || [ -z "$pid" ]; then
                continue
            fi
            
            # Skip if ranger or nvim is running (they handle their own titles)
            if has_special_process "$pid"; then
                continue
            fi
            
            # Skip if title already indicates ranger or nvim
            if echo "$title" | grep -qiE "(ranger|nvim|vim|neovim)"; then
                continue
            fi
            
            # Get current working directory
            local cwd=$(get_shell_cwd "$pid")
            
            if [ -n "$cwd" ]; then
                local dirname=$(basename "$cwd")
                
                # Check if directory has changed
                local last_dir=$(grep "^${address}:" "$state_file" 2>/dev/null | cut -d: -f2)
                
                if [ "$dirname" != "$last_dir" ]; then
                    echo "[$(date +%H:%M:%S)] Window $address (PID: $pid) - CWD: $dirname"
                    
                    # Try to send title update (note: this may not work if terminal doesn't accept it)
                    send_title_update "$pid" "$dirname"
                    
                    # Update state
                    grep -v "^${address}:" "$state_file" > "${state_file}.tmp" 2>/dev/null || true
                    echo "${address}:${dirname}" >> "${state_file}.tmp"
                    mv "${state_file}.tmp" "$state_file"
                    
                    echo "$address|$pid|$dirname" >> /tmp/alacritty-pwd-mappings.log
                fi
            fi
        done
        
        sleep 2
    done
}

# Start monitoring
monitor_and_log &
MONITOR_PID=$!

# Cleanup on exit
trap "kill $MONITOR_PID 2>/dev/null; exit" SIGTERM SIGINT

# Keep script running
wait $MONITOR_PID
