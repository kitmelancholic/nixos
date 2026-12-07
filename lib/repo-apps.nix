{ pkgs }:

let
  staticCheckCommand = ''
    treefmt --tree-root "$PWD" --ci --excludes hosts/nixos/hardware-configuration.nix .
    statix check --ignore hosts/nixos/hardware-configuration.nix
    deadnix --fail --exclude hosts/nixos/hardware-configuration.nix .
  '';

  fmtScript = pkgs.writeShellApplication {
    name = "repo-fmt";
    runtimeInputs = [ pkgs.nixfmt-tree ];
    # The exclude holds with arguments too: `nix fmt -- --no-cache` must not
    # reformat the generated hardware file.
    text = ''
      [ "$#" -gt 0 ] || set -- .
      exec treefmt --tree-root "$PWD" --excludes hosts/nixos/hardware-configuration.nix "$@"
    '';
  };

in

{
  inherit staticCheckCommand;
  scripts = {
    fmt = fmtScript;
  };
}
