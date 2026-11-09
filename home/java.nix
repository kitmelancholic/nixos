{ pkgs, ... }:

let
  inherit (pkgs) jdk;
in
{
  home.packages = [ jdk ];

  home.sessionVariables.JAVA_HOME = "${jdk.home}";
}
