{ config, pkgs, ... }:

{

  security.rtkit.enable       = true;
  services.pulseaudio.enable  = false;
  hardware.enableAllFirmware  = true;
  services.pipewire = {
    enable            = true;
    alsa.enable       = true;
    alsa.support32Bit = true;
    pulse.enable      = true;
    jack.enable       = true;
    wireplumber = {
      enable = true;
      # Prefer Bluetooth outputs as the default sink so the volume keys follow them
      extraConfig."51-bluez-priority"."monitor.bluez.rules" = [
        {
          matches = [ { "node.name" = "~bluez_output.*"; } ];
          actions.update-props = {
            "priority.session" = 3000;
            "priority.driver"  = 3000;
          };
        }
      ];
    };
  };

  environment.systemPackages = with pkgs; [
    wireplumber    # Audio session manager
    alsa-utils     # ALSA CLI tools
    pavucontrol    # PulseAudio volume control GUI
    playerctl      # Media player control
  ];

}
