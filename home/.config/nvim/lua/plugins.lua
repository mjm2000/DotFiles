-- File: ~/.config/nvim/lua/plugins.lua

-- This file can be loaded by calling `lua require('plugins')` from your init.vim

-- Only required if you have packer configured as `opt`
vim.cmd([[packadd packer.nvim]])

return require('packer').startup(function(use)
  -- Packer can manage itself
  use 'wbthomason/packer.nvim'

  -- UI Enhancements
  use 'itchyny/lightline.vim'               -- Status line
  use 'morhetz/gruvbox'                     -- Colorscheme
  use 'PhilRunninger/nerdtree-visual-selection' -- NERDTree visual selection

  -- File Navigation
  use 'scrooloose/nerdtree'                 -- File explorer
  use 'rbgrouleff/bclose.vim'               -- Close buffers without closing windows

  -- Language Support
  use 'elzr/vim-json'                       -- JSON support
  use 'ocaml/vim-ocaml'                     -- OCaml support
  use 'octol/vim-cpp-enhanced-highlight'    -- C++ syntax highlighting
  use 'vim-scripts/c.vim'                   -- C/C++ support
  use 'elixir-editors/vim-elixir'           -- Elixir support
  use 'alvan/vim-closetag'                  -- Auto-close HTML/XML tags
  use 'ap/vim-css-color'                    -- CSS color preview
  use 'baskerville/vim-sxhkdrc'             -- sxhkdrc support
  use 'github/copilot.vim'                  -- GitHub Copilot
  use 'mjm2000/ps.vim'                      -- PowerShell support
  use 'manicmaniac/coconut.vim'             -- Coconut (Python variant) support
  use { 'McSinyx/vim-octave', ft = 'octave' } -- Octave support

  -- LSP and Debugging
  use 'neovim/nvim-lspconfig'               -- LSP configuration
  use 'williamboman/mason.nvim'             -- Package manager for LSP servers
  use 'williamboman/mason-lspconfig.nvim'   -- Mason integration for LSP
  use 'scalameta/nvim-metals'               -- Scala Metals support
  use 'mfussenegger/nvim-dap'               -- Debug Adapter Protocol
  use {"nvim-treesitter/nvim-treesitter", branch = 'master', lazy = false, build = ":TSUpdate" }

  -- Utilities
  use 'nvim-lua/plenary.nvim'               -- Lua utility functions
  use 'mhinz/vim-grepper'                   -- Grep-like search
  use { 'neoclide/coc.nvim', branch = 'release' } -- Intellisense engine
  use {'Shougo/vimproc.vim',  run = 'make' } 
  end)
