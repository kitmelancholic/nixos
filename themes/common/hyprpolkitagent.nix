# Polkit agent for every theme: the shells have none of their own (Noctalia
# runs with shell.polkit_agent = false), so this module fills the polkit role.
{ pkgs, ... }:

{
  dangonix.roles.polkit = {
    name = "hyprpolkitagent";
    unit = "hyprpolkitagent.service";
    registered = "Adding new listener";
  };

  systemd.user.services.hyprpolkitagent = {
    Unit = {
      Description = "Hyprland polkit authentication agent";
      After = [ "graphical-session.target" ];
      PartOf = [ "graphical-session.target" ];
      ConditionEnvironment = "WAYLAND_DISPLAY";
    };
    Service = {
      ExecStart = "${pkgs.hyprpolkitagent}/libexec/hyprpolkitagent";
      Restart = "on-failure";
      Slice = "session.slice";
      TimeoutStopSec = "5sec";
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };
}
