# While power-profiles-daemon is on `performance`, hold a Wayland idle
# inhibitor: the screen neither locks nor turns off. Theme-independent: both
# shells' idle daemons respect idle inhibitors.
{ pkgs, ... }:

let
  watch = pkgs.writeShellApplication {
    name = "performance-awake-watch";
    runtimeInputs = with pkgs; [
      glib # gdbus
      power-profiles-daemon
      systemd
    ];
    text = ''
      apply() {
        if [ "$(powerprofilesctl get 2>/dev/null || true)" = performance ]; then
          systemctl --user start performance-awake-inhibit.service
        else
          systemctl --user stop performance-awake-inhibit.service
        fi
      }

      apply
      # One line per ActiveProfile change (and other property changes).
      while read -r _; do
        apply
      done < <(gdbus monitor --system --dest org.freedesktop.UPower.PowerProfiles \
        --object-path /org/freedesktop/UPower/PowerProfiles)
    '';
  };
in
{
  systemd.user.services.performance-awake = {
    Unit = {
      Description = "Keep the screen awake on the performance power profile";
      After = [ "graphical-session.target" ];
      PartOf = [ "graphical-session.target" ];
      ConditionEnvironment = "WAYLAND_DISPLAY";
    };
    Service = {
      ExecStart = "${watch}/bin/performance-awake-watch";
      ExecStopPost = "${pkgs.systemd}/bin/systemctl --user stop performance-awake-inhibit.service";
      Restart = "always";
      RestartSec = "5s";
      Slice = "session.slice";
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };

  systemd.user.services.performance-awake-inhibit = {
    Unit = {
      Description = "Idle inhibitor for the performance power profile";
      PartOf = [ "graphical-session.target" ];
      ConditionEnvironment = "WAYLAND_DISPLAY";
    };
    Service = {
      ExecStart = "${pkgs.wlinhibit}/bin/wlinhibit";
      Slice = "session.slice";
    };
  };
}
