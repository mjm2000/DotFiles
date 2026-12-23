# This is a sample commands.py.  You can add your own commands here.
#
# Please refer to commands_full.py for all the default commands and a complete
# documentation.  Do NOT add them all here, or you may end up with defunct
# commands when upgrading ranger.

# A simple command for demonstration purposes follows.
# -----------------------------------------------------------------------------

from __future__ import (absolute_import, division, print_function)

# You can import any python module as needed.
import os

# You always need to import ranger.api.commands here to get the Command class:
from ranger.api.commands import Command


# Any class that is a subclass of "Command" will be integrated into ranger as a
# command.  Try typing ":my_edit<ENTER>" in ranger!
class my_edit(Command):
    # The so-called doc-string of the class will be visible in the built-in
    # help that is accessible by typing "?c" inside ranger.
    """:my_edit <filename>

    A sample command for demonstration purposes that opens a file in an editor.
    """

    # The execute method is called when you run this command in ranger.
    def execute(self):
        # self.arg(1) is the first (space-separated) argument to the function.
        # This way you can write ":my_edit somefilename<ENTER>".
        if self.arg(1):
            # self.rest(1) contains self.arg(1) and everything that follows
            target_filename = self.rest(1)
        else:
            # self.fm is a ranger.core.filemanager.FileManager object and gives
            # you access to internals of ranger.
            # self.fm.thisfile is a ranger.container.file.File object and is a
            # reference to the currently selected file.
            target_filename = self.fm.thisfile.path

        # This is a generic function to print text in ranger.
        self.fm.notify("Let's edit the file " + target_filename + "!")

        # Using bad=True in fm.notify allows you to print error messages:
        if not os.path.exists(target_filename):
            self.fm.notify("The given file does not exist!", bad=True)
            return

        # This executes a function from ranger.core.acitons, a module with a
        # variety of subroutines that can help you construct commands.
        # Check out the source, or run "pydoc ranger.core.actions" for a list.
        self.fm.edit_file(target_filename)

    # The tab method is called when you press tab, and should return a list of
    # suggestions that the user will tab through.
    # tabnum is 1 for <TAB> and -1 for <S-TAB> by default
    def tab(self, tabnum):
        # This is a generic tab-completion function that iterates through the
        # content of the current directory.
        return self._tab_directory_content()

class cut_to_buffer(Command):
    """:cut_to_buffer
    Cut selected files into the same buffer as copy."""
    def execute(self):
        files = self.fm.thistab.get_selection()
        self.fm.copy_buffer = files
        self.fm.cut = True   # tells ranger this is a "cut" (move) operation
        self.fm.notify(f"Cut {len(files)} file(s) to buffer.")


# Hook to update terminal title when directory changes
import sys

def update_title_hook(signal):
    """Update terminal title with current directory"""
    fm = signal.fm
    if fm.thisdir:
        dirname = os.path.basename(os.path.abspath(fm.thisdir.path))
        if not dirname:
            dirname = "/"
        # Send escape sequence to update terminal title
        escape_seq = '\033]0;ranger: {}\007'.format(dirname)
        sys.stdout.write(escape_seq)
        sys.stdout.flush()

# Register the hook
try:
    from ranger.api.signals import signal_bind
    signal_bind('cd', update_title_hook)
except (ImportError, AttributeError):
    # Try alternative import
    try:
        import ranger.core.signals
        ranger.core.signals.signal_bind('cd', update_title_hook)
    except (ImportError, AttributeError):
        pass
