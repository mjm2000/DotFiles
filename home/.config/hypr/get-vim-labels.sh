#!/bin/bash

# Helper script to get current vim file labels for all Alacritty windows
# Usage: ./get-vim-labels.sh

echo "Alacritty windows with vim files:"
echo "=================================="

hyprctl clients -j 2>/dev/null | jq -r '.[] | select(.class == "Alacritty") | "\(.address)|\(.title)|\(.pid)|\(.workspace.name)"' 2>/dev/null | while IFS='|' read -r address title pid workspace; do
    if [ -n "$address" ] && [ -n "$title" ]; then
        # Check if title contains a file path (vim typically sets terminal title with file path)
        if echo "$title" | grep -qE '[\/].*'; then
            vim_file=$(echo "$title" | sed -E 's/.*[\/]([^\/]+)$/\1/' | sed 's/ - VIM$//' | sed 's/^VIM - //' | xargs)
            if [ -n "$vim_file" ] && [ "$vim_file" != "Alacritty" ]; then
                echo "Window: $address | Workspace: $workspace | Vim file: $vim_file"
            fi
        elif echo "$title" | grep -qiE "(vim|neovim|nvim)"; then
            vim_file=$(echo "$title" | sed -E 's/.*[\/]([^\/]+).*/\1/' | sed -E 's/\s*-\s*(VIM|vim|Vim|NEOVIM|neovim|NVIM|nvim).*//' | xargs)
            if [ -n "$vim_file" ] && [ "$vim_file" != "$title" ] && [ "$vim_file" != "Alacritty" ]; then
                echo "Window: $address | Workspace: $workspace | Vim file: $vim_file"
            else
                echo "Window: $address | Workspace: $workspace | Title: $title"
            fi
        else
            echo "Window: $address | Workspace: $workspace | Title: $title (no vim file detected)"
        fi
    fi
done
