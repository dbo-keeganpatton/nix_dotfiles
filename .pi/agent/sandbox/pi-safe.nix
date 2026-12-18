# Wiring for pi-safe. Paste the `pi-safe = ...` binding into the `let` of
# nixos/packages/default.nix and add `pi-safe` to its environment.systemPackages.
# (nixos/ is root-owned, so this file lives next to the script instead.)
{ pkgs, unstable }:
pkgs.writeTextFile {
  name = "pi-safe";
  executable = true;
  destination = "/bin/pi-safe";
  text = builtins.replaceStrings
    [ "#!/usr/bin/env bash" "@bwrap@" "@pi@" ]
    [ "#!${pkgs.bash}/bin/bash"
      "${pkgs.bubblewrap}/bin/bwrap"
      "${unstable.pi-coding-agent}/bin/pi" ]
    (builtins.readFile ./pi-safe.sh);
}
