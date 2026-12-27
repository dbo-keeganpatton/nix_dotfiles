# AGENTS.md — dotfiles repo guide for coding agents

Read this first. It covers what this repo is, how it is wired into the live
system, and the rules for changing it.

## What this repo is

The single source of truth for **one** NixOS desktop: host `eyelady_core`
(x86_64, NVIDIA prime offload laptop, Hyprland on Wayland). It holds two things:

1. **The NixOS system config**, as a flake (`flake.nix` + `nixos/`).
2. **User dotfiles** (`.config/`, `.bashrc`, `.tmux.conf`, `.pi/`) that are
   *symlinked live* into `$HOME`.

There is no multi-host setup, and home-manager is not wired in (see Gotchas).

## How it's linked to the live system (important)

| Live path            | Points to                       |
|----------------------|---------------------------------|
| `/etc/nixos`         | `~/dotfiles/nixos/`             |
| `~/.config`          | `~/dotfiles/.config/` (the WHOLE dir) |
| `~/.bashrc`          | `~/dotfiles/.bashrc`            |
| `~/.tmux.conf`       | `~/dotfiles/.tmux.conf`         |

As a result:
- **Editing anything under `.config/` changes the running desktop right away**
  (Hyprland reloads its config on save, and waybar reloads on `pkill -SIGUSR2 waybar`).
- Every app writes into `.config/`, so it fills up with junk (Discord, Chrome,
  Godot, Steam game data, cookies...). `.gitignore` ignores `.config/*` and
  **allow-lists** the dirs that are tracked. To track a new app's config, add a
  `!.config/<app>/` line to `.gitignore`. Never `git add -f` app state, caches,
  cookies or tokens.

## Layout

```
dotfiles/
├── flake.nix                 # inputs + nixosConfigurations.eyelady_core
├── flake.lock
├── AGENTS.md / CLAUDE.md     # this guide (CLAUDE.md just imports AGENTS.md)
├── README.md                 # human-facing overview + screenshot
├── nixos/
│   ├── configuration.nix     # main config: imports, users, environment.systemPackages
│   ├── hardware-configuration.nix  # generated; don't hand-edit
│   ├── packages/
│   │   ├── default.nix       # custom derivations / scripts (keybind-helper,
│   │   │                     #   dynamic-wallpaper, mpv-play, kittybrowser)
│   │   └── mpv-play.py       # source for mpv-play (paths substituted at build)
│   └── nix_modules/          # one concern per file, imported by configuration.nix
│       ├── desktop_environment.nix  # Hyprland, SDDM (astronaut theme), bar/launcher/terminals
│       ├── graphics.nix      # NVIDIA prime offload
│       ├── gaming.nix        # Steam, gamescope
│       ├── sound.nix         # PipeWire
│       ├── networking.nix, bluetooth.nix, services.nix
│       ├── environment_variables.nix  # Wayland session vars
│       ├── power.nix         # TLP: throttles on battery only, AC stays full performance
│       └── ai.nix            # ollama, intentionally NOT imported (disabled)
├── .config/                  # tracked: hypr, waybar, wofi, kitty, foot, alacritty,
│                             #   nvim, yazi, btop, fastfetch, Thunar, waypaper, starship.toml
├── .pi/agent/                # config for the pi coding agent (auth.json & sessions are gitignored)
└── public/                   # README images, wofi icons
```

## Wallpaper palette (matugen)

Colours follow the wallpaper. waypaper's `post_command` runs `palette-apply
$wallpaper` (`nixos/packages/default.nix`), which samples the image (a frame, for
videos), runs matugen, and reloads waybar / kitty / hyprland.
- **Edit the templates** in `.config/matugen/templates/` and `config.toml`, never
  the outputs. Outputs are gitignored: `*.generated.*`, `waybar/config.jsonc`,
  `fastfetch/config.jsonc`. On a fresh clone run `palette-apply` once.
- `style.css` (waybar, wofi) uses `@accent`, `@idle`, `@plate`... from
  `colors.generated.css`; hyprland uses `$accent_active/$accent_inactive`
  (defaults in `hyprland.conf`); kitty overrides the base colours only.
- Warning gold and the weather colours are deliberately fixed.

## Flake & package conventions

- Inputs: `nixpkgs` (nixos-25.11, the default `pkgs`), `nixpkgs-unstable`
  (passed in as `pkgs-unstable`, aliased `unstable` in modules), plus
  `herdr`, `zen-browser-flake` and `rex` (its nixosModule is loaded in `flake.nix`).
- `allowUnfree = true`. Packages from stable go in as `pkg`, newer ones as `unstable.pkg`.
- **Adding a package:**
  - In nixpkgs → add it to `environment.systemPackages` in
    `nixos/configuration.nix` (or the matching module) with a short aligned
    `# comment`, following the column style already there.
  - From a flake → add an input in `flake.nix`, bind it in the `let` of
    `configuration.nix` (as `herdr` / `zen-browser` are), then list it.
  - Not packaged anywhere → write a derivation in `nixos/packages/default.nix`
    (see `kittybrowser`: `buildRustPackage` + `fetchFromGitHub`, with `cargoHash`
    obtained by building once with `lib.fakeHash`). Add it to that file's
    `environment.systemPackages`.
- **Always check that a package name exists** before adding it, e.g.
  `nix eval --raw .#nixosConfigurations.eyelady_core.pkgs.<name>.name`
  (for unstable, use `nix search github:nixos/nixpkgs/nixos-unstable <name>`).

## Build / verify / apply

```bash
# Flakes only see git-tracked files: `git add` new files first!
git add -A
# Verify without touching the system (no sudo needed):
nix build --no-link .#nixosConfigurations.eyelady_core.config.system.build.toplevel
# Apply (needs sudo, which is the user's call; ask before running it):
sudo nixos-rebuild switch --flake /home/keegan/dotfiles#eyelady_core
```

An agent should run the `nix build` check after every Nix change. Leave
`nixos-rebuild switch` to the user unless they ask.

## Gotchas

- `flake.nix`, `flake.lock`, `README.md` and most of `nixos/` are **root-owned**.
  Editing them as `keegan` may need `sudo` (past sessions used `sudo sed` /
  `sudo install`). Keep ownership as it is.
- `.config/home-manager/home.nix` exists but is **not** imported by the flake,
  so it does nothing unless home-manager is run on its own.
- `ai.nix` is deliberately left out of `imports`.
- The default terminal is **kitty**, and terminal tools here lean on the kitty
  graphics protocol (`mpv-play`, `kb`). That protocol does not work inside tmux.
- Keybinds live in `.config/hypr/hyprland.conf`. `SUPER+i` shows them through
  `keybind-helper`, which greps lines starting with `bind =`, so keep that format.
- Don't commit secrets: `.config/gh/hosts.yml`, `.pi/agent/auth.json`,
  browser/Discord profiles, `.claude/settings.local.json`.

Nix GCs weekly (14 days) and `/boot` keeps 10 entries, so rollbacks reach ~2 weeks.

## Git

- Single branch `main`. Commit messages are short and lowercase (`add chawan`, `flake`).
- Commit or push only when the user asks.
