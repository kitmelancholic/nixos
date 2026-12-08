{
  lib,
  pkgs,
  src,
  staticCheckCommand,
  hyprlandPkg,
  profileRegistry,
  profileHomes,
  homeConfigurations,
  username,
  host,
  # the dangonix package, for cli-plain
  dangonix,
}:

let
  inherit (profileRegistry) themes;
  profileIds = builtins.sort builtins.lessThan (builtins.attrNames themes);

  duplicates = xs: lib.unique (lib.filter (x: lib.count (y: y == x) xs > 1) xs);

  registryProblems = lib.concatLists (
    [
      (lib.optional (
        !builtins.elem profileRegistry.default profileIds
      ) "state.json theme ${profileRegistry.default} is not in the registry")
      (map (name: "duplicate name ${name}") (duplicates (map (id: themes.${id}.name) profileIds)))
      (map (module: "duplicate module ${module}") (
        duplicates (map (id: toString themes.${id}.module) profileIds)
      ))
      (map (id: "duplicate dangonix.theme.id ${id}") (
        duplicates (map (id: profileHomes.${id}.config.dangonix.theme.id) profileIds)
      ))
    ]
    ++ map (
      id:
      let
        entry = themes.${id};
        isText = value: builtins.isString value && value != "";
      in
      lib.optional (builtins.match "[a-z0-9][a-z0-9-]*" id == null) "${id}: invalid id"
      ++ lib.optional (
        builtins.attrNames entry != [
          "description"
          "module"
          "name"
          "status"
        ]
      ) "${id}: manifest fields must be exactly name, description, module, status"
      ++ lib.optional (
        !builtins.elem (entry.status or null) [
          "stable"
          "experimental"
        ]
      ) "${id}: status must be stable or experimental"
      ++ lib.optional (!isText (entry.name or null)) "${id}: name must be a non-empty string"
      ++ lib.optional (
        !isText (entry.description or null)
      ) "${id}: description must be a non-empty string"
      ++ lib.optional (
        !(entry ? module && builtins.pathExists entry.module)
      ) "${id}: module path does not exist"
      ++
        lib.optional (profileHomes.${id}.config.dangonix.theme.id != id)
          "${id}: dangonix.theme.id is ${profileHomes.${id}.config.dangonix.theme.id}"
    ) profileIds
  );

  registry =
    assert lib.assertMsg (
      registryProblems == [ ]
    ) "registry: ${lib.concatStringsSep "; " registryProblems}";
    pkgs.runCommand "registry-check" { } "touch $out";

  # `dangonix` builds homeConfigurations.<username>-<theme> (home_target in
  # lib/dangonix/dangonix.sh); `<username>` alone is the default theme.
  targetProblems =
    lib.optional (!homeConfigurations ? ${username}) "homeConfigurations.${username} is missing"
    ++ lib.concatMap (
      id:
      let
        name = "${username}-${id}";
      in
      if !homeConfigurations ? ${name} then
        [ "homeConfigurations.${name} is missing" ]
      else
        lib.optional (
          homeConfigurations.${name}.activationPackage.drvPath != profileHomes.${id}.activationPackage.drvPath
        ) "homeConfigurations.${name} is not theme ${id}"
    ) profileIds;

  targets =
    assert lib.assertMsg (targetProblems == [ ]) "targets: ${lib.concatStringsSep "; " targetProblems}";
    pkgs.runCommand "targets-check" { } "touch $out";

  # A bind key is `mod .. " + X"` (Lua inline) or a plain string; the
  # resolved form puts modifiers in a fixed order joined by " + ".
  modifierOrder = [
    "SUPER"
    "CTRL"
    "ALT"
    "SHIFT"
  ];

  luaText =
    value:
    if builtins.isString value then
      value
    else if (value._type or null) == "lua-inline" then
      value.expr
    else
      throw "bind: unsupported value ${builtins.toJSON value}";

  resolveKey =
    arg:
    let
      matched = builtins.match ''mod \.\. "(.*)"'' (luaText arg);
      text = if builtins.isString arg then arg else "mod${builtins.head matched}";
      parts = lib.splitString " + " text;
      modifierRank =
        modifier:
        let
          name = if modifier == "mod" then "SUPER" else lib.toUpper modifier;
          rank = lib.lists.findFirstIndex (known: known == name) null modifierOrder;
        in
        if rank == null then
          throw "bind: unknown modifier ${modifier} in ${text}"
        else
          { inherit name rank; };
      modifiers = lib.sort (a: b: a.rank < b.rank) (map modifierRank (lib.init parts));
    in
    assert builtins.isString arg || matched != null;
    lib.concatStringsSep " + " (map (modifier: modifier.name) modifiers ++ [ (lib.last parts) ]);

  resolveBind =
    bind:
    let
      args = bind._args;
    in
    {
      key = resolveKey (builtins.elemAt args 0);
      action = luaText (builtins.elemAt args 1);
      flags = if builtins.length args > 2 then builtins.elemAt args 2 else { };
    };

  resolvedBinds = lib.genAttrs profileIds (
    id: map resolveBind (profileHomes.${id}.config.wayland.windowManager.hyprland.settings.bind or [ ])
  );

  bindsFixture =
    pkgs.runCommand "binds-fixture-check"
      {
        nativeBuildInputs = [
          pkgs.diffutils
          pkgs.jq
        ];
        # Readable with `nix eval --raw .#checks.<system>.binds-fixture.bindsJson`.
        bindsJson = builtins.toJSON resolvedBinds;
      }
      ''
        ${lib.concatMapStringsSep "\n" (id: ''
          jq -S . ${../tests/binds + "/${id}.json"} > fixture-${id}.json
          jq -S . ${
            pkgs.writeText "binds-${id}.json" (builtins.toJSON resolvedBinds.${id})
          } > resolved-${id}.json
          diff -u fixture-${id}.json resolved-${id}.json
        '') profileIds}
        touch $out
      '';

  # Design check 3: an exclusive role has exactly one enabled provider (the
  # theme's declaration, whose user unit is wanted by a target, and no other
  # known program that does the same job). The rules live in
  # themes/contract.nix, whose assertions fail with the same messages; the
  # check collects them for every theme.
  providers =
    let
      problems = lib.concatMap (id: profileHomes.${id}.config.dangonix.providerProblems) profileIds;
    in
    assert lib.assertMsg (problems == [ ]) "providers: ${lib.concatStringsSep "; " problems}";
    pkgs.runCommand "providers-check" { } "touch $out";

  # Design check 4: the core binds are all there (a key for every role the
  # theme fills), each has a description, and no two binds share a resolved key.
  bindingProblems =
    id:
    let
      config = profileHomes.${id}.config;
      keys = map (bind: bind.key) resolvedBinds.${id};
      core = config.dangonix.hyprland.binds;
    in
    map (key: "theme ${id}: key ${key} is bound twice") (duplicates keys)
    ++ lib.optionals config.dangonix.hyprland.coreBinds (
      lib.concatMap (
        entry:
        lib.optional (
          !builtins.isString (entry.description or null) || entry.description == ""
        ) "theme ${id}: the bind ${luaText entry.key} has no description"
        ++ lib.optional (
          !builtins.elem (resolveKey entry.key) keys
        ) "theme ${id}: role key ${luaText entry.key} is not bound"
      ) core
    );

  bindings =
    let
      problems = lib.concatMap bindingProblems profileIds;
    in
    assert lib.assertMsg (problems == [ ]) "bindings: ${lib.concatStringsSep "; " problems}";
    pkgs.runCommand "bindings-check" { } "touch $out";

  # Design check 5: the first word of every role command is in the theme's
  # home-path/bin or an absolute store path.
  roleCommands =
    id:
    let
      roles = profileHomes.${id}.config.dangonix.roles;
      commands = lib.collect builtins.isString (
        lib.getAttrs [
          "launcher"
          "session"
          "osd"
          "screenshot"
          "windowSwitcher"
          "controlCenter"
          "settings"
        ] roles
      );
    in
    lib.unique (map (command: lib.head (lib.splitString " " command)) commands);

  executables = pkgs.runCommand "executables-check" { } ''
    ${lib.concatMapStrings (id: ''
      for word in ${lib.escapeShellArgs (roleCommands id)}; do
        case $word in
        # A store path is here only through string context (`''${pkg}/bin/x`).
        /nix/store/*) [ -f "$word" ] && [ -x "$word" ] || {
             echo "theme ${id}: role command $word is not an executable store path" >&2
             failed=1
           } ;;
        *) bin=${profileHomes.${id}.config.home.path}/bin/$word
           [ -f "$bin" ] && [ -x "$bin" ] || {
             echo "theme ${id}: role command $word is not in home-path/bin" >&2
             failed=1
           } ;;
        esac
      done
    '') profileIds}
    [ -z "''${failed:-}" ]
    touch $out
  '';

  # Design check 7: the command table of dangonix, and the agents' rules for
  # it fixed by its grammar (every command takes --dry; read rows ignore it).
  commandRows = import ./dangonix/commands.nix;
  scriptLines = lib.splitString "\n" (builtins.readFile ./dangonix/dangonix.sh);

  # The lines of `<name>() {` .. `}` in dangonix.sh, or null.
  functionBody =
    name:
    let
      start = lib.lists.findFirstIndex (line: line == "${name}() {") null scriptLines;
      rest = lib.drop (start + 1) scriptLines;
    in
    if start == null then
      null
    else
      lib.take (lib.lists.findFirstIndex (line: line == "}") (builtins.length rest) rest) rest;
  rowFunction = row: "cmd_${lib.replaceStrings [ "-" ] [ "_" ] row.id}";
  callsPlanned = lib.any (line: builtins.match "[[:space:]]*planned( .*)?" line != null);
  # A non-read command implements --dry: its function, or a cmd_ function it
  # calls, stops at `planned` (which prints the plan under --dry).
  implementsDry =
    body:
    callsPlanned body
    ||
      lib.any
        (
          callee:
          let
            calleeBody = functionBody callee;
          in
          calleeBody != null && callsPlanned calleeBody
        )
        (
          lib.concatMap (
            line: lib.flatten (builtins.filter builtins.isList (builtins.split "(cmd_[a-z_]+)" line))
          ) body
        );

  claudePermissions = (lib.importJSON "${src}/.claude/settings.json").permissions or { };
  claudeDangonix =
    lib.concatMap
      (
        kind:
        map (rule: "${kind} ${rule}") (
          lib.filter (lib.hasPrefix "Bash(dangonix") (claudePermissions.${kind} or [ ])
        )
      )
      (
        lib.filter (kind: builtins.isList claudePermissions.${kind}) (builtins.attrNames claudePermissions)
      );
  # Every prefix_rule(..) of the Codex rules without comments, whitespace or
  # quote style, so a rule split over lines reads as one on a line.
  codexRules =
    let
      code = lib.concatMapStrings (line: lib.head (lib.splitString "#" line)) (
        lib.splitString "\n" (builtins.readFile "${src}/.codex/rules/dangonix.rules")
      );
    in
    map (rule: "prefix_rule(${rule}") (
      lib.tail (
        lib.splitString "prefix_rule(" (lib.replaceStrings [ " " "\t" "\r" "'" ] [ "" "" "" "\"" ] code)
      )
    );
  codexDangonix = lib.filter (
    rule: builtins.match ''.*pattern=\["dangonix".*'' rule != null
  ) codexRules;
  sorted = builtins.sort builtins.lessThan;
  # Every command an agent must not run for real: the settings ask for each.
  askNames = lib.unique (map (row: row.name) (lib.filter (row: row.agent == "ask") commandRows));

  commandProblems =
    lib.concatMap (
      row:
      let
        body = functionBody (rowFunction row);
      in
      lib.optional (!(row ? effect && row ? agent)) "${row.id}: needs effect and agent"
      ++ lib.optional (
        row ? agent
        && !(lib.elem row.agent [
          "allow"
          "ask"
        ])
      ) "${row.id}: agent is allow or ask"
      ++ lib.optional (
        (row.agent or null) == "allow" && (row.effect or null) != "read"
      ) "${row.id}: agent = allow only for read commands"
      ++ lib.optional (body == null) "${row.id}: dangonix.sh has no ${rowFunction row}"
      ++ lib.optional (
        body != null && (row.effect or null) != "read" && !implementsDry body
      ) "${row.id}: ${rowFunction row} does not implement --dry (it never calls planned)"
    ) commandRows
    ++
      lib.optional
        (
          sorted claudeDangonix != sorted (
            [
              "allow Bash(dangonix --dry *)"
              "allow Bash(dangonix check *)"
              "allow Bash(dangonix check)"
            ]
            ++ map (name: "ask Bash(dangonix ${name}*)") askNames
          )
        )
        ".claude/settings.json: the dangonix rules must be exactly the allow rules for `dangonix --dry *` and `dangonix check [*]` and an ask rule `dangonix <name>*` for each command with agent = ask, found: ${builtins.toJSON claudeDangonix}"
    ++
      lib.optional
        (
          sorted codexDangonix != sorted (
            [
              ''prefix_rule(pattern=["dangonix","--dry"],decision="allow")''
              ''prefix_rule(pattern=["dangonix","check"],decision="allow")''
            ]
            ++ map (
              name:
              ''prefix_rule(pattern=${
                builtins.toJSON ([ "dangonix" ] ++ lib.splitString " " name)
              },decision="prompt")''
            ) askNames
          )
        )
        ".codex/rules/dangonix.rules: the dangonix rules must be exactly the allow rules for `dangonix --dry` and `dangonix check` and a prompt rule for each command with agent = ask, found: ${builtins.toJSON codexDangonix}";

  commands =
    assert lib.assertMsg (
      commandProblems == [ ]
    ) "commands: ${lib.concatStringsSep "; " commandProblems}";
    pkgs.runCommand "commands-check" { } "touch $out";

  # Role commands reach Hyprland verbatim: each command goes through the core
  # binds' execCmd, and Lua 5.4 with exec_cmd stubbed must hand back exactly
  # the bytes of the command, read from a file outside the escaping.
  luaEscaping =
    let
      inherit (import ../home/hyprland/lua-helpers.nix { inherit lib; }) execCmd;
      commands = [
        "noctalia msg panel-toggle launcher"
        ''notify-send "a \"b\"" 'c\d' ''
        "sh -c 'echo $HOME ]] [=[ ]=]'"
        "printf 'one\ntwo\ttab'"
      ];
      cases = lib.imap1 (index: command: {
        inherit index;
        action = execCmd command;
        expected = pkgs.writeText "lua-escaping-${toString index}" command;
      }) commands;
      script = pkgs.writeText "lua-escaping.lua" ''
        local got
        hl = { dsp = { exec_cmd = function(command) got = command end } }
        local function expected(path)
          local file = assert(io.open(path, "rb"))
          local text = file:read("a")
          file:close()
          return text
        end
        ${lib.concatMapStringsSep "\n" (case: ''
          got = nil
          ${case.action}
          assert(got == expected("${case.expected}"), "case ${toString case.index}: got " .. tostring(got))
        '') cases}
      '';
    in
    pkgs.runCommand "lua-escaping-check" { nativeBuildInputs = [ pkgs.lua5_4 ]; } ''
      lua ${script}
      touch $out
    '';

  # cli-plain (design 5, "Вивід"): every row of the command table, against a
  # fixture checkout and stubs, writes no escape byte in a pipe, with --json
  # or for an agent on a TTY; with CLICOLOR_FORCE=1 in a pipe some does.
  # Exit codes are not checked: errors must be plain too.
  cliPlain =
    let
      zip = "../FoundryVTT-Linux-14.361.zip";
      # The arguments after the global flags; mutations get --dry.
      invocations = {
        status = [ "status" ];
        doctor = [ "doctor" ];
        help = [
          "help"
          "theme"
        ];
        commands = [ "commands" ];
        version = [ "version" ];
        history = [ "history" ];
        check = [
          "check"
          "--fast"
        ];
        switch = [ "switch" ];
        update = [ "update" ];
        theme = [ "theme" ];
        theme-set = [
          "theme"
          "beta"
        ];
        foundry-list = [
          "foundry"
          "list"
        ];
        foundry-status = [
          "foundry"
          "status"
        ];
        foundry-logs = [
          "foundry"
          "logs"
        ];
        foundry-start = [
          "foundry"
          "start"
        ];
        foundry-stop = [
          "foundry"
          "stop"
        ];
        foundry-restart = [
          "foundry"
          "restart"
        ];
        foundry-open = [
          "foundry"
          "open"
        ];
        foundry-import = [
          "foundry"
          "import"
          zip
        ];
        foundry-upgrade = [
          "foundry"
          "upgrade"
          zip
        ];
        foundry-add = [
          "foundry"
          "add"
          "second"
          zip
          "--port"
          "30001"
        ];
        foundry-remove = [
          "foundry"
          "remove"
          "main"
        ];
        firmware = [
          "firmware"
          "--refresh"
        ];
        firmware-update = [
          "firmware"
          "update"
        ];
      };
      missing = lib.filter (row: !(invocations ? ${row.id})) commandRows;
      calls = lib.concatMapStrings (
        row:
        "run ${row.id} ${
          lib.escapeShellArgs (lib.optional (row.effect != "read") "--dry" ++ invocations.${row.id})
        }\n"
      ) commandRows;
      # An evaluation error in the form nix prints it, at the fixture's flake.nix.
      evalError = pkgs.writeText "nix-eval-error" ''
        error:
               … while evaluating the attribute 'outPath'
                 at /nix/store/00000000000000000000000000000000-source/flake.nix:3:5:
                    2|   outputs = _: {
                    3|     lib = missing;
                     |     ^
                    4|   };

               error: undefined variable 'missing'
               at /nix/store/00000000000000000000000000000000-source/flake.nix:3:11:
                    2|   outputs = _: {
                    3|     lib = missing;
                     |           ^
                    4|   };
      '';
      stubs = pkgs.symlinkJoin {
        name = "cli-plain-stubs";
        paths = [
          (pkgs.writeShellScriptBin "nix" ''
            case "$*" in
            *'#lib.themes'*)
              echo '{"alpha":{"name":"Alpha","description":"the first"},"beta":{"name":"Beta","description":"the second"}}'
              ;;
            *)
              cat ${evalError} >&2
              exit 1
              ;;
            esac
          '')
          (pkgs.writeShellScriptBin "systemctl" ''
            case "$*" in
            *is-active*)
              [[ "$*" == *--quiet* ]] || echo inactive
              exit 3
              ;;
            esac
          '')
          (pkgs.writeShellScriptBin "journalctl" ''
            case "$*" in
            *json*) echo '{"__REALTIME_TIMESTAMP":"1700000000000000","MESSAGE":"started"}' ;;
            *) echo 'Nov 14 22:13:20 nixos foundryvtt[1]: started' ;;
            esac
          '')
          (pkgs.writeShellScriptBin "dconf" "echo \"'prefer-dark'\"")
          (pkgs.writeShellScriptBin "fwupdmgr" ''
            case "$1" in
            get-devices) echo '{"Devices":[{"Name":"System Firmware","Version":"1.0"}]}' ;;
            get-updates) echo '{"Devices":[{"Name":"System Firmware","Version":"1.0","Releases":[{"Version":"1.1"}]}]}' ;;
            *) echo "fwupdmgr $1: done" ;;
            esac
          '')
          (pkgs.writeShellScriptBin "systemd-run" "exit 1")
        ];
      };
      fixtureFlake = pkgs.writeText "flake.nix" ''
        {
          outputs = _: {
            lib = missing;
          };
        }
      '';
      fixtureState = pkgs.writeText "state.json" (
        builtins.toJSON {
          theme = "alpha";
          foundry.instances.main = {
            version = "14.0.0+361";
            port = 30000;
          };
        }
      );
      fixtureLock = pkgs.writeText "flake.lock" (
        builtins.toJSON {
          nodes = {
            root.inputs = {
              nixpkgs = "nixpkgs";
              hyprland = "hyprland";
            };
            nixpkgs.locked.rev = "a";
            hyprland.locked.rev = "b";
          };
          root = "root";
          version = 7;
        }
      );
    in
    assert lib.assertMsg (missing == [ ]) (
      lib.concatMapStringsSep "; " (row: "${row.id}: no invocation in cli-plain") missing
    );
    pkgs.runCommand "cli-plain-check"
      {
        nativeBuildInputs = with pkgs; [
          git
          gnugrep
          util-linux
        ];
      }
      ''
        unset CLAUDECODE DANGONIX_AGENT NO_COLOR CLICOLOR_FORCE
        export HOME=$PWD/home TERM=xterm-256color SHELL=${pkgs.runtimeShell}
        mkdir -p "$HOME/.config/dangonix" fixture/lib/dangonix
        echo alpha > "$HOME/.config/dangonix/theme-id"
        : > FoundryVTT-Linux-14.361.zip

        # The package's script with the stubs first in PATH (line 6).
        sed '6s|^export PATH="|export PATH="${stubs}/bin:|' ${dangonix}/bin/dangonix > dangonix
        grep -q '^export PATH="${stubs}/bin:' dangonix || {
          echo "cli-plain: line 6 of the dangonix script is not its PATH"
          exit 1
        }
        chmod +x dangonix
        dangonix=$PWD/dangonix

        cd fixture
        cp ${fixtureFlake} flake.nix
        cp ${fixtureState} state.json
        cp ${fixtureLock} flake.lock
        cp ${src}/lib/dangonix/commands.nix lib/dangonix/commands.nix
        git init -q
        git add .
        git -c user.name=cli-plain -c user.email=cli-plain@localhost commit -qm fixture

        failed=0 forced=0
        # check <id> <mode> <command line>: its output has no escape byte.
        check() {
          local lines
          lines=$(grep -c $'\e' out || true)
          if [ "$lines" != 0 ]; then
            echo "cli-plain: $1 ($3) in $2: $lines lines with an escape byte:"
            grep $'\e' out | head -n 3 | cat -v
            failed=1
          fi
        }
        # run <id> <args…>: the command in the three modes, and forced.
        run() {
          local id=$1 line
          shift
          line="dangonix $*"
          timeout 60 "$dangonix" "$@" </dev/null 2>&1 | cat > out || true
          check "$id" pipe "$line"
          timeout 60 "$dangonix" --json "$@" </dev/null 2>&1 | cat > out || true
          check "$id" --json "$line"
          CLAUDECODE=1 timeout 60 script -qec "$(printf '%q ' "$dangonix" "$@")" /dev/null </dev/null > out || true
          check "$id" "CLAUDECODE=1 on a TTY" "$line"
          CLICOLOR_FORCE=1 timeout 60 "$dangonix" "$@" </dev/null 2>&1 | cat > out || true
          forced=$((forced + $(grep -c $'\e' out || true)))
        }
        ${calls}
        if [ "$forced" = 0 ]; then
          echo "cli-plain: no command wrote an escape byte with CLICOLOR_FORCE=1: the check sees nothing"
          failed=1
        fi
        [ "$failed" = 0 ]
        touch $out
      '';

  hyprlandCheck =
    id:
    let
      hyprlandLua = profileHomes.${id}.config.xdg.configFile."hypr/hyprland.lua".text;
    in
    pkgs.runCommand "hyprland-check-${id}"
      {
        nativeBuildInputs = [
          pkgs.lua5_4
          hyprlandPkg
        ];
      }
      ''
        export XDG_RUNTIME_DIR="$TMPDIR/runtime"
        mkdir -p "$XDG_RUNTIME_DIR"
        config="$TMPDIR/hyprland.lua"
        cat ${pkgs.writeText "hyprland.lua" hyprlandLua} > "$config"
        luac -p "$config"
        Hyprland --verify-config --config "$config"
        touch "$out"
      '';
in
{
  static =
    pkgs.runCommand "static-checks"
      {
        nativeBuildInputs = with pkgs; [
          deadnix
          nixfmt-tree
          statix
        ];
      }
      ''
        cp -r --no-preserve=mode ${src} repo
        cd repo
        ${staticCheckCommand}
        touch $out
      '';
  # noctalia-runtime-keys changes only the named keys, on fixtures in the sandbox.
  noctalia-runtime-keys =
    let
      runtimeKeys = import ../themes/noctalia/runtime-keys.nix;
      script = runtimeKeys.mkScript pkgs runtimeKeys.keys;
      real = pkgs.writeText "settings-real.toml" ''
        # saved by Noctalia
        [shell]
        font_family = "Inter"  # keep
        telemetry_enabled = true # ping
        offline_mode = false

        [accessibility]
        ui_scale = 1.25
      '';
      realExpected = pkgs.writeText "settings-real.expected" ''
        # saved by Noctalia
        [shell]
        font_family = "Inter"  # keep
        telemetry_enabled = false # ping
        offline_mode = false

        [accessibility]
        ui_scale = 1.25
      '';
      onlyOther = pkgs.writeText "settings-other.toml" ''
        [accessibility]
        ui_scale = 1.25
      '';
      onlyOtherExpected = pkgs.writeText "settings-other.expected" ''
        [accessibility]
        ui_scale = 1.25

        [shell]
        telemetry_enabled = false
      '';
      created = pkgs.writeText "settings-created.expected" ''
        [shell]
        telemetry_enabled = false
      '';
    in
    pkgs.runCommand "noctalia-runtime-keys-check" { nativeBuildInputs = [ script ]; } ''
      cp ${real} real.toml
      cp ${onlyOther} other.toml
      : > empty.toml
      chmod u+w *.toml
      for f in real other empty; do noctalia-runtime-keys $f.toml; done
      noctalia-runtime-keys missing/dir/settings.toml
      diff -u ${realExpected} real.toml
      diff -u ${onlyOtherExpected} other.toml
      diff -u ${created} empty.toml
      diff -u ${created} missing/dir/settings.toml
      cp real.toml again.toml
      noctalia-runtime-keys again.toml
      cmp real.toml again.toml
      touch $out
    '';
  inherit
    registry
    targets
    providers
    bindings
    executables
    commands
    ;
  binds-fixture = bindsFixture;
  lua-escaping = luaEscaping;
  cli-plain = cliPlain;
  host = host.config.system.build.toplevel;
}
// lib.mergeAttrsList (
  map (id: {
    "home-${id}" = profileHomes.${id}.activationPackage;
    "hyprland-${id}" = hyprlandCheck id;
  }) profileIds
)
