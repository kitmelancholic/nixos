# Caelestia fills every role of the contract (themes/contract.nix); the
# commands are the ones the core binds (home/hyprland/binds.nix) call.
# Caelestia's shell IPC where it has one, wpctl and brightnessctl where it
# has none (its OSD follows PipeWire and the backlight itself).
_:

let
  caelestia = command: "caelestia ${command}";
  drawer = name: caelestia "shell drawers toggle ${name}";
  shell = {
    name = "caelestia";
    unit = "caelestia.service";
  };
in
{
  dangonix.roles = {
    launcher = drawer "launcher";
    session = drawer "session";
    osd = {
      volumeUp = "wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+";
      volumeDown = "wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-";
      volumeMute = "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle";
      micMute = "wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle";
      brightnessUp = caelestia "shell brightness set +5%";
      brightnessDown = caelestia "shell brightness set 5%-";
      keyboardBacklightUp = "brightnessctl -d '*::kbd_backlight' set +1";
      keyboardBacklightDown = "brightnessctl -d '*::kbd_backlight' set 1-";
    };
    screenshot = {
      region = caelestia "screenshot -r";
      full = caelestia "screenshot";
    };

    lock = shell;
    idle = shell;
    bar = shell;
    notifications = shell;
    wallpaper = shell;

    palette = "shell";
    toolkit = "none";

    # ALT+Tab is the theme's own Hyprland dispatcher bind (default.nix).
    windowSwitcher = null;
    controlCenter = drawer "dashboard";
    settings = caelestia "shell nexus open";
  };
}
