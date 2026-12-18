#!/usr/bin/env bash
# pi-safe: run pi inside a bubblewrap sandbox.
#
#   pi-safe [--ssh] [--no-net] [--bind PATH]... [--] [pi args...]
#
# What pi can see:
#   /                 read-only (system, /nix/store, /etc)
#   $PWD              read-write (the project; refused if it is $HOME or /)
#   ~/.pi             read-write (pi config + sessions)
#   ~/.claude{,.json} read-write (claude login used by the claude-bridge)
#   ~/.cache          a private dir (~/.cache/pi-sandbox), not your real cache
#   ~/.gitconfig, ~/.config/git   read-only

# Hidden: the rest of $HOME (ssh keys, gh token, browser/Discord profiles,
#   other projects), /run/user (wayland, dbus, pipewire sockets), /mnt, /media.
# Not CPU/RAM/GPU limited, unless PI_MEM_MAX / PI_CPU_QUOTA are set.
#
#   --ssh        expose ~/.ssh read-only and SSH_AUTH_SOCK (needed for git push)
#   --no-net     no network at all (local models only; claude-bridge won't work)
#   --bind PATH  also bind PATH read-write (repeatable)
#   PI_MEM_MAX=8G PI_CPU_QUOTA=400%  cap resources via systemd-run --user
set -euo pipefail

BWRAP=@bwrap@
PI=@pi@

ssh=0 net=1; extra=()
while [ $# -gt 0 ]; do
  case "$1" in
    --ssh) ssh=1 ;;
    --no-net) net=0 ;;
    --bind) shift; extra+=("$(readlink -f -- "$1")") ;;
    --) shift; break ;;
    *) break ;;
  esac
  shift
done

cwd=$(pwd -P)
if [ "$cwd" = "$HOME" ] || [ "$cwd" = "/" ]; then
  echo "pi-safe: refusing to give write access to $cwd; cd into a project first." >&2
  exit 1
fi

args=(
  --ro-bind / /
  --dev /dev
  --proc /proc
  --tmpfs /tmp
  --tmpfs /run/user
  --tmpfs "$HOME"
  --unshare-pid --unshare-ipc --unshare-uts
  --die-with-parent
  --setenv HOME "$HOME"
  --setenv PI_SANDBOX 1
  --chdir "$cwd"
)
for d in /mnt /media; do [ -d "$d" ] && args+=(--tmpfs "$d"); done
[ "$net" = 1 ] || args+=(--unshare-net)

# DRI render nodes are not bound: pi does no GPU work.
mkdir -p "$HOME/.cache/pi-sandbox"
args+=(--bind "$HOME/.cache/pi-sandbox" "$HOME/.cache")

# pi config: ~/.pi is a symlink into the dotfiles repo, so bind the real dir.
pi_real=$(readlink -f "$HOME/.pi")
args+=(--bind "$pi_real" "$pi_real")
[ "$pi_real" = "$HOME/.pi" ] || args+=(--symlink "$pi_real" "$HOME/.pi")

for p in "$HOME/.claude" "$HOME/.claude.json"; do
  [ -e "$p" ] && args+=(--bind "$p" "$p")
done
for p in "$HOME/.gitconfig" "$HOME/.config/git"; do
  [ -e "$p" ] && args+=(--ro-bind "$p" "$p")
done

# project last so it wins if it overlaps with anything above
args+=(--bind "$cwd" "$cwd")
# If the project holds a .config (e.g. the dotfiles repo, where ~/.config lives),
# blank out app dirs with credentials/profiles.
for d in gh chromium google-chrome BraveSoftware discord discordptb mozilla zen heroic; do
  [ -d "$cwd/.config/$d" ] && args+=(--tmpfs "$cwd/.config/$d")
done
for p in "${extra[@]}"; do args+=(--bind "$p" "$p"); done

if [ "$ssh" = 1 ]; then
  [ -d "$HOME/.ssh" ] && args+=(--ro-bind "$HOME/.ssh" "$HOME/.ssh")
  if [ -n "${SSH_AUTH_SOCK:-}" ] && [ -S "$SSH_AUTH_SOCK" ]; then
    args+=(--ro-bind "$SSH_AUTH_SOCK" "$SSH_AUTH_SOCK")
  fi
else
  for v in SSH_AUTH_SOCK; do args+=(--unsetenv "$v"); done
fi

# tokens that must not leak into the sandbox
for v in GH_TOKEN GITHUB_TOKEN GITLAB_TOKEN NPM_TOKEN AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY \
         AWS_SESSION_TOKEN OPENAI_API_KEY GOOGLE_API_KEY HF_TOKEN; do
  args+=(--unsetenv "$v")
done

launch=("$BWRAP" "${args[@]}" "$PI" "$@")

if [ -n "${PI_MEM_MAX:-}${PI_CPU_QUOTA:-}" ]; then
  props=()
  [ -n "${PI_MEM_MAX:-}" ] && props+=(-p "MemoryMax=$PI_MEM_MAX")
  [ -n "${PI_CPU_QUOTA:-}" ] && props+=(-p "CPUQuota=$PI_CPU_QUOTA")
  exec systemd-run --user --scope --quiet "${props[@]}" "${launch[@]}"
fi
exec "${launch[@]}"
