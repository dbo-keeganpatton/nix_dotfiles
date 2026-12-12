# Hypr-Nix

Minimal, fast NixOS + Hyprland dotfiles managed as a flake.

## Sample Setup

![sample image](./public/example.png)

## Stack

- **WM**: Hyprland
- **Bar**: Waybar (Evangelion-style, see `.config/waybar/README.md`)
- **Launcher**: Wofi
- **Terminal**: Kitty (plus a Herdr multiplexer for agent workflows)
- **Editor**: Neovim
- **Shell prompt**: Starship
- **Display manager**: SDDM (sddm-astronaut theme)
- **Idle / lock**: Hypridle / Hyprlock
- **Browser**: Zen
- **Coding agent**: pi (config in `.pi/`)

## Structure

```
dotfiles/
├── flake.nix                        # Flake inputs + nixosConfigurations.eyelady_core
├── nixos/
│   ├── configuration.nix            # Main system config, imports all modules
│   ├── hardware-configuration.nix   # Auto-generated hardware config
│   ├── packages/
│   │   ├── default.nix              # Custom derivations (keybind-helper, mpv-play, etc.)
│   │   └── mpv-play.py              # Source for mpv-play
│   └── nix_modules/
│       ├── desktop_environment.nix  # Hyprland, SDDM, desktop packages
│       ├── gaming.nix               # Steam, Gamescope, gaming deps
│       ├── graphics.nix             # NVIDIA prime offload config
│       ├── sound.nix                # Pipewire, audio packages
│       ├── networking.nix           # NetworkManager, SSH, hosts
│       ├── bluetooth.nix            # Bluetooth config
│       ├── services.nix             # System services (gvfs, printing, etc.)
│       ├── environment_variables.nix # Wayland session variables
│       └── ai.nix                   # Ollama; intentionally not imported
├── .config/                         # User configs (hypr, nvim, waybar, kitty, etc.)
├── .pi/                             # pi coding agent config and extensions
└── public/                          # README images, wofi icons
```

## Rebuild

```bash
sudo nixos-rebuild switch --flake /home/keegan/dotfiles#eyelady_core
```
