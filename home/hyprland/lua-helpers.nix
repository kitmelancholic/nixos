{ lib }:

let
  lua = lib.generators.mkLuaInline;
  mkArgs = args: { _args = args; };
in
rec {
  inherit lua;

  # A Lua string literal that evaluates to exactly `s` (quotes, backslashes,
  # newlines escaped); a plain string keeps its "..." text.
  luaString = lib.generators.toLua { };

  # The action that runs a shell command (a role command in home/hyprland/binds.nix).
  execCmd = command: "hl.dsp.exec_cmd(${luaString command})";

  mkEnv =
    name: value:
    mkArgs [
      name
      value
    ];

  mkBind =
    key: action:
    mkArgs [
      key
      (lua action)
    ];

  mkBindWithFlags =
    key: action: flags:
    mkArgs [
      key
      (lua action)
      flags
    ];

  mkModBind = key: action: mkBind (lua ''mod .. " + ${key}"'') action;
  mkShiftModBind = key: action: mkBind (lua ''mod .. " + SHIFT + ${key}"'') action;
}
