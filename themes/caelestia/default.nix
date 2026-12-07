{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:

let
  helpers = import ../../home/hyprland/lua-helpers.nix { inherit lib; };
in
{
  imports = [
    inputs.caelestia.homeManagerModules.default
    ../common/hyprpolkitagent.nix
    ./roles.nix
  ];

  # Caelestia does not write color-scheme; switch to "shell" once it does.
  dangonix.look.appearance = "dark";

  assertions = [
    {
      assertion = config.programs.caelestia.enable;
      message = "Caelestia profile: programs.caelestia.enable must be true";
    }
    {
      assertion = config.programs.caelestia.systemd.enable;
      message = "Caelestia profile: programs.caelestia.systemd.enable must be true";
    }
    {
      assertion = config.programs.caelestia.cli.enable;
      message = "Caelestia profile: programs.caelestia.cli.enable must be true";
    }
    {
      assertion = config.systemd.user.services.caelestia.Service.KillMode == "process";
      message = "Caelestia profile: caelestia.service must keep KillMode=process (apps launched from the shell live in its cgroup)";
    }
  ];

  # Apps start from the shell live in caelestia.service's cgroup; stopping the
  # unit (home activation) must not kill them.
  systemd.user.services.caelestia.Service.KillMode = "process";

  programs.caelestia = {
    enable = true;
    systemd.enable = true;
    cli.enable = true;
    cli.settings.theme = {
      enableGtk = false;
      # toolkit = "none": nobody themes Qt (no QT_QPA_PLATFORMTHEME); stop the
      # CLI writing qtengine files no app reads.
      enableQt = false;
    };
  };

  # The volume and keyboard-backlight roles call these (Caelestia has no IPC).
  home.packages = [
    pkgs.wireplumber
    pkgs.brightnessctl
  ];

  # windowSwitcher is empty: ALT+Tab is a Hyprland dispatcher, not a role command.
  wayland.windowManager.hyprland.settings.bind = [
    (helpers.mkBind "ALT + Tab" "hl.dsp.window.cycle_next()")
  ];
}
