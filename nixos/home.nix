# Home Manager config for jimmy: personal apps, dev tools and desktop tools.
# Loaded by configuration.nix through the Home Manager NixOS module, so
# `sudo nixos-rebuild switch` (the `rn` alias) applies it together with the system.
#
# Only packages are managed here. Dotfiles (~/.zshrc, Hyprland config, ...) are
# left untouched.

{ pkgs, ... }:

{
  home.username = "jimmy";
  home.homeDirectory = "/home/jimmy";

  home.packages = with pkgs; [
    # --- Own projects ---
    (import /home/jimmy/projects/victoria_2_parser/nix/packages.nix { inherit pkgs; }).default

    # --- Hyprland desktop tools ---
    alacritty
    waybar
    wofi
    grim
    slurp
    swappy
    wl-clipboard
    pavucontrol
    pulsemixer
    mission-center
    xfce.thunar

    # --- Browsers and chat ---
    brave
    discord
    telegram-desktop
    teams-for-linux
    signal-export
    spotify

    # --- Office, documents, finance ---
    gnucash
    gnumeric
    abiword
    sc-im
    zathura
    pandoc
    texliveFull
    translate-shell
    ledger-live-desktop

    # --- Media ---
    gimp
    sxiv
    vlc
    mplayer
    ffmpeg
    yt-dlp
    rtorrent

    # --- Games ---
    atlauncher
    protontricks
    steam-run
    wineWow64Packages.stable
    winetricks

    # --- Shell tools ---
    fzf
    ripgrep
    jq
    ranger
    deer
    atool
    neofetch
    rclone
    gh
    dpkg

    # --- Development ---
    claude-code
    neovim
    cmake
    binutils
    gdb
    lldb
    llvm
    ctags
    nodejs
    jdk8_headless
    nil
    pyright
    lua
    lua-language-server
    (python313.withPackages (ps: with ps; [
      pyspread
      pyqt6
      pandas
      matplotlib
      numpy
      plotly
    ]))
    ocamlPackages.ocaml
    ocamlPackages.opam-state
    ocamlPackages.merlin
    ocamlPackages.ocaml-lsp
    ocamlPackages.ocamlformat
    ocamlPackages.findlib
    ocamlPackages.utop
    ocamlPackages.cmdliner
    ocamlPackages.dune_3
  ];

  # Version of Home Manager this config was first written for. Do not change.
  home.stateVersion = "25.11";
}
