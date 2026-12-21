{ config, lib, pkgs, ... }:

let
  # Xenia 15 (Clevo EC, WMI GUIDs ABBC0F6B/6C/6D): tuxedo_io exposes the
  # "fans back to auto" call that Fn+F1 (fan boost) needs on Linux.
  #
  # tuxedo_compatibility_check refuses to load anything unless DMI vendor is
  # "TUXEDO" or the CPU is <= Intel 12th gen. This laptop reports vendor
  # "ADATA" with a 14th-gen HX CPU, so every module fails with ENODEV.
  # Patch the check to also accept this exact board name.
  tuxedo-drivers = config.boot.kernelPackages.tuxedo-drivers.overrideAttrs (old: {
    postPatch = (old.postPatch or "") + ''
      substituteInPlace src/tuxedo_compatibility_check/tuxedo_compatibility_check.c \
        --replace-fail \
          'if (dmi_check_system(tuxedo_dmi_string_match)' \
          'if (dmi_match(DMI_BOARD_NAME, "XENIA 15G") || dmi_check_system(tuxedo_dmi_string_match)'
    '';
  });
in
{
  # Equivalent of hardware.tuxedo-drivers.enable, but with the patched package.
  # tuxedo-rs force-enables the stock module, which would add the unpatched
  # drivers too and collide in the kernel-modules buildEnv.
  hardware.tuxedo-drivers.enable = lib.mkForce false;
  boot.extraModulePackages = [ tuxedo-drivers ];
  boot.kernelModules       = [ "tuxedo_keyboard" "tuxedo_io" ];
  services.udev.packages   = [ tuxedo-drivers ];

  hardware.tuxedo-rs = {
    enable = true;
    tailor-gui.enable = true;
  };
}
