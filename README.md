# DotFiles

My NixOS + Hyprland setup: zsh, Neovim, Alacritty, Waybar, ranger and helper scripts.

## Deploy

```sh
git clone https://github.com/mjm2000/DotFiles ~/projects/DotFiles
cd ~/projects/DotFiles
./deploy.sh status   # preview
./deploy.sh          # link everything into $HOME
./deploy.sh nixos    # NixOS only: install the system config and rebuild
```

Files in `$HOME` become symlinks into this repo, so editing a config edits the repo.
Anything replaced is moved to `~/.dotfiles-backup/`. Track a new file with
`./deploy.sh add ~/.config/foo/bar`.

## Layout

| Path | Contents |
|---|---|
| `home/` | Mirrors `$HOME` |
| `nixos/` | `configuration.nix` (system essentials) and `home.nix` (Home Manager packages) |
| `legacy/` | Old i3/polybar setup, not deployed |

## Not in the repo

- **API keys:** put `export NAME=value` lines in `~/.config/shell/secrets` (chmod 600).
- **wayvnc login and key:** `~/.config/wayvnc/`.
- **Wallpapers:** `hyprpaper.conf` expects them in `~/.config/hypr/`.
- **Neovim plugins:** install [packer.nvim](https://github.com/wbthomason/packer.nvim), then run `:PackerSync`.
- **User services:** turn on with `systemctl --user enable --now organize-downloads.timer wayvnc.service`.
- **Machine-specific:** monitor names in `hyprland.conf`, and `/home/jimmy` paths in `nixos/`.
