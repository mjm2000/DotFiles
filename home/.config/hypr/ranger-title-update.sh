#!/bin/bash

# Script to monitor ranger instances and update Alacritty window titles
# with the current directory name

# Function to find ranger process for a terminal
find_ranger_in_terminal() {
    local term_pid="$1"
    
    # Check direct children
    local ranger_pid=$(pgrep -P "$term_pid" -x ranger 2>/dev/null | head -1)
    if [ -n "$ranger_pid" ]; then
        echo "$ranger_pid"
        return 0
    fi
    
    # Check all descendants
    local all_children=$(pstree -p "$term_pid" 2>/dev/null | grep -oP 'ranger\([0-9]+\)' | grep -oP '[0-9]+' | head -1)
    if [ -n "$all_children" ]; then
        echo "$all_children"
        return 0
    fi
    
    return 1
}

# Function to get current directory from ranger process
get_ranger_directory() {
    local ranger_pid="$1"
    
    # Try to get current working directory from process
    local cwd=$(readlink -f "/proc/${ranger_pid}/cwd" 2>/dev/null)
    if [ -n "$cwd" ] && [ -d "$cwd" ]; then
        basename "$cwd"
        return 0
    fi
    
    return 1
}

# Function to update terminal title
update_terminal_title() {
    local term_pid="$1"
    local dirname="$2"
    
    # Send escape sequence to update terminal title
    # This requires sending input to the terminal, which is complex
    # The ranger plugin should handle this, but we'll log it here
    echo "[$(date +%H:%M:%S)] Ranger in terminal $term_pid - Directory: $dirname" >> /tmp/ranger-titles.log
}

# Function to monitor and update window titles
monitor_ranger_windows() {
    local state_file="/tmp/ranger-state.txt"
    touch "$state_file"
    
    while true; do
        # Get all Alacritty windows
        local alacritty_windows=$(hyprctl clients -j 2>/dev/null | jq -r '.[] | select(.class == "Alacritty") | "\(.address)|\(.title)|\(.pid)"' 2>/dev/null)
        
        # Process each Alacritty window
        echo "$alacritty_windows" | while IFS='|' read -r address title pid; do
            if [ -z "$address" ] || [ -z "$pid" ]; then
                continue
            fi
            
            # Check if title indicates ranger
            if echo "$title" | grep -qi "ranger"; then
                # Find ranger process in this terminal
                local ranger_pid=$(find_ranger_in_terminal "$pid")
                
                if [ -n "$ranger_pid" ]; then
                    # Get current directory
                    local dirname=$(get_ranger_directory "$ranger_pid")
                    
                    if [ -n "$dirname" ]; then
                        # Check if directory has changed
                        local last_dir=$(grep "^${address}:" "$state_file" 2>/dev/null | cut -d: -f2)
                        
                        if [ "$dirname" != "$last_dir" ]; then
                            echo "[$(date +%H:%M:%S)] Window $address - ranger directory: $dirname"
                            
                            # Update state
                            grep -v "^${address}:" "$state_file" > "${state_file}.tmp" 2>/dev/null || true
                            echo "${address}:${dirname}" >> "${state_file}.tmp"
                            mv "${state_file}.tmp" "$state_file"
                            
                            echo "$address|$pid|$dirname" >> /tmp/ranger-mappings.log
                        fi
                    fi
                fi
            fi
        done
        
        sleep 2
    done
}

# Start monitoring
monitor_ranger_windows &
MONITOR_PID=$!

# Cleanup on exit
trap "kill $MONITOR_PID 2>/dev/null; exit" SIGTERM SIGINT

# Keep script running
wait $MONITOR_PID
