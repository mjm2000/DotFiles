"""
Ranger plugin to update terminal title with current directory
This ensures Alacritty tabs show the current directory name
"""

from __future__ import (absolute_import, division, print_function)

import os
import sys


def update_terminal_title(path):
    """Update terminal title with the current directory name"""
    if not path:
        return
    
    # Get just the directory name (basename)
    dirname = os.path.basename(os.path.abspath(path))
    if not dirname:
        # If we're at root, show "/"
        dirname = "/"
    
    # Send escape sequence to update terminal title (Alacritty compatible)
    # Format: \033]0;title\007
    escape_seq = '\033]0;ranger: {}\007'.format(dirname)
    sys.stdout.write(escape_seq)
    sys.stdout.flush()


# Hook into ranger's initialization
def hook_init(fm):
    """Called when ranger starts"""
    # Update title on startup
    if fm.thisdir:
        update_terminal_title(fm.thisdir.path)


def hook_ready(fm):
    """Called when ranger is ready"""
    # Update title when ready
    if fm.thisdir:
        update_terminal_title(fm.thisdir.path)


# Hook into directory changes
def hook_cd(signal):
    """Called when directory changes"""
    fm = signal.fm
    if fm.thisdir:
        update_terminal_title(fm.thisdir.path)


# Register hooks using ranger's API
import ranger.api

# Hook into initialization
ranger.api.hook_init(hook_init)
ranger.api.hook_ready(hook_ready)

# Hook into directory change signal
try:
    # Try different ways to bind to the cd signal
    if hasattr(ranger.api, 'signal_bind'):
        ranger.api.signal_bind('cd', hook_cd)
    elif hasattr(ranger.api, 'signals'):
        ranger.api.signals.signal_bind('cd', hook_cd)
    else:
        # Try importing signals module directly
        from ranger.core.signals import signal_bind
        signal_bind('cd', hook_cd)
except (AttributeError, TypeError, ImportError):
    # If signal binding doesn't work, the commands.py hook will handle it
    pass
