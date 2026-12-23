#!/bin/bash

# Script to monitor Alacritty windows and update their titles based on nvim open files
# This script queries nvim instances directly and ensures window titles are updated

# Function to get nvim server address from a process
get_nvim_server() {
    local pid="$1"
    
    # Try to find server socket in common locations
    local server_file="$XDG_RUNTIME_DIR/nvim.${pid}.0"
    if [ -S "$server_file" ] 2>/dev/null; then
        echo "$server_file"
        return 0
    fi
    
    # Try to find any nvim server socket for this PID
    local server=$(find "$XDG_RUNTIME_DIR" -name "nvim.*" -type s 2>/dev/null | grep "$pid" | head -1)
    if [ -n "$server" ] && [ -S "$server" ]; then
        echo "$server"
        return 0
    fi
    
    # Try to get server from process arguments
    local listen_arg=$(ps -p "$pid" -o args= 2>/dev/null | grep -oP '--listen\s+\K[^\s]+' 2>/dev/null | head -1)
    if [ -n "$listen_arg" ]; then
        if [ -S "$listen_arg" ]; then
            echo "$listen_arg"
            return 0
        fi
    fi
    
    return 1
}

# Function to query nvim for the current file using remote API
get_nvim_file() {
    local pid="$1"
    local server=$(get_nvim_server "$pid")
    
    if [ -n "$server" ] && [ -S "$server" ]; then
        # Query nvim for the current buffer file name
        local file=$(nvim --server "$server" --remote-expr "expand('%:t')" 2>/dev/null)
        if [ -n "$file" ] && [ "$file" != "null" ] && [ "$file" != "" ] && [ "$file" != " " ]; then
            echo "$file"
            return 0
        fi
        
        # Try getting full path and extract filename
        local full_path=$(nvim --server "$server" --remote-expr "expand('%:p')" 2>/dev/null)
        if [ -n "$full_path" ] && [ "$full_path" != "null" ] && [ "$full_path" != "" ]; then
            basename "$full_path"
            return 0
        fi
    fi
    
    return 1
}

# Function to update terminal title via nvim
update_title_via_nvim() {
    local nvim_pid="$1"
    local filename="$2"
    local server=$(get_nvim_server "$nvim_pid")
    
    if [ -n "$server" ] && [ -S "$server" ]; then
        # Use nvim to set the terminal title
        # This sends an escape sequence to update the title
        nvim --server "$server" --remote-expr "execute(\"let &titlestring='$filename'\")" >/dev/null 2>&1
        nvim --server "$server" --remote-expr "set title" >/dev/null 2>&1
        
        # Also try setting it via the terminal escape sequence through nvim
        nvim --server "$server" --remote-expr "system(\"printf '\\033]0;$filename\\007'\")" >/dev/null 2>&1
    fi
}

# Function to find nvim process for a terminal
find_nvim_in_terminal() {
    local term_pid="$1"
    
    # Check direct children
    local nvim_pid=$(pgrep -P "$term_pid" -x nvim 2>/dev/null | head -1)
    if [ -n "$nvim_pid" ]; then
        echo "$nvim_pid"
        return 0
    fi
    
    # Check all descendants
    local all_children=$(pstree -p "$term_pid" 2>/dev/null | grep -oP 'nvim\([0-9]+\)' | grep -oP '[0-9]+' | head -1)
    if [ -n "$all_children" ]; then
        echo "$all_children"
        return 0
    fi
    
    return 1
}

# Function to monitor and update window titles
monitor_and_update_titles() {
    local state_file="/tmp/alacritty-nvim-state.txt"
    touch "$state_file"
    
    while true; do
        # Get all Alacritty windows
        local alacritty_windows=$(hyprctl clients -j 2>/dev/null | jq -r '.[] | select(.class == "Alacritty") | "\(.address)|\(.title)|\(.pid)"' 2>/dev/null)
        
        # Process each Alacritty window
        echo "$alacritty_windows" | while IFS='|' read -r address title pid; do
            if [ -z "$address" ] || [ -z "$pid" ]; then
                continue
            fi
            
            # Find nvim process in this terminal
            local nvim_pid=$(find_nvim_in_terminal "$pid")
            
            if [ -n "$nvim_pid" ]; then
                # Query nvim for the current file
                local nvim_file=$(get_nvim_file "$nvim_pid")
                
                if [ -n "$nvim_file" ] && [ "$nvim_file" != "Alacritty" ]; then
                    # Check if file has changed by checking state file
                    local last_file=$(grep "^${address}:" "$state_file" 2>/dev/null | cut -d: -f2)
                    
                    if [ "$nvim_file" != "$last_file" ]; then
                        echo "[$(date +%H:%M:%S)] Window $address - nvim file: $nvim_file"
                        
                        # Update title via nvim (as a backup, nvim should already update it automatically)
                        update_title_via_nvim "$nvim_pid" "$nvim_file"
                        
                        # Store the mapping
                        grep -v "^${address}:" "$state_file" > "${state_file}.tmp" 2>/dev/null || true
                        echo "${address}:${nvim_file}" >> "${state_file}.tmp"
                        mv "${state_file}.tmp" "$state_file"
                        
                        echo "$address|$pid|$nvim_file" >> /tmp/alacritty-nvim-mappings.log
                    fi
                fi
            fi
        done
        
        sleep 2
    done
}

# Start monitoring
monitor_and_update_titles &
MONITOR_PID=$!

# Cleanup on exit
trap "kill $MONITOR_PID 2>/dev/null; exit" SIGTERM SIGINT

# Keep script running
wait $MONITOR_PID
