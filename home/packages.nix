{
  inputs,
  pkgs,
  pkgsUnstable,
  ...
}:

let
  kindlegen = pkgs.stdenvNoCC.mkDerivation {
    pname = "kindlegen";
    version = "2.9";

    src = pkgs.fetchurl {
      url = "https://registry.npmjs.org/@hakuneko/kindlegen-binaries/-/kindlegen-binaries-2.9.0-3.tgz";
      hash = "sha256-Thpd2seTZgRNT1NXdMa7shSKyNR+be0+hJqx2/Wmek4=";
    };

    installPhase = ''
      install -Dm755 bin/linux/amd64/kindlegen "$out/bin/kindlegen"
    '';

    meta = {
      description = "Amazon KindleGen e-book compiler for KCC MOBI conversion";
      homepage = "https://github.com/ciromattia/kcc/wiki/Installation#kindlegen";
      license = pkgs.lib.licenses.unfree;
      platforms = [ "x86_64-linux" ];
    };
  };

  # `pi install npm:…` runs npm (into ~/.pi/agent/npm). Suffix, not prefix:
  # the agent's bash tool inherits this PATH, so a project's node still wins.
  piWithNpm = pkgs.symlinkJoin {
    inherit (pkgsUnstable.pi-coding-agent) name meta;
    paths = [ pkgsUnstable.pi-coding-agent ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      wrapProgram $out/bin/pi --suffix PATH : ${pkgs.lib.makeBinPath [ pkgsUnstable.nodejs ]} \
        --set-default NPM_CONFIG_UPDATE_NOTIFIER false
    '';
  };

  # OpenSpec telemetry is opt-out; the wrapper turns it off wherever openspec
  # runs (terminal, agents), not only in shells that read session variables.
  openspecNoTelemetry = pkgs.symlinkJoin {
    inherit (pkgsUnstable.openspec) name meta;
    paths = [ pkgsUnstable.openspec ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      wrapProgram $out/bin/openspec --set OPENSPEC_TELEMETRY 0
    '';
  };

  # Not in nixpkgs; upstream Electron AppImage. In-app updates won't apply
  # (read-only store): bump version + hash here instead.
  learnharness =
    let
      pname = "learnharness";
      version = "0.6.1";
      src = pkgs.fetchurl {
        url = "https://github.com/amosblomqvist/learnharness/releases/download/v${version}/LearnHarness-${version}-x86_64.AppImage";
        hash = "sha256-uKAz63QhZ3iT2W5JiLMBU/3+T8bw3EVveUcWG7oEG5g=";
      };
      contents = pkgs.appimageTools.extractType2 { inherit pname version src; };
    in
    pkgs.appimageTools.wrapType2 {
      inherit pname version src;
      extraInstallCommands = ''
        desktop=$(find ${contents} -maxdepth 1 -name '*.desktop' | head -n1)
        install -Dm644 "$desktop" $out/share/applications/learnharness.desktop
        sed -i 's|^Exec=[^ ]*|Exec=learnharness|' $out/share/applications/learnharness.desktop
        if [ -d ${contents}/usr/share/icons ]; then
          cp -r ${contents}/usr/share/icons $out/share/
        fi
      '';
      meta = {
        description = "Agent harness for learning";
        homepage = "https://github.com/amosblomqvist/learnharness";
        license = pkgs.lib.licenses.agpl3Only;
        platforms = [ "x86_64-linux" ];
        mainProgram = "learnharness";
      };
    };

  kccWithKindlegen = pkgs.kcc.overrideAttrs (old: {
    makeWrapperArgs = old.makeWrapperArgs ++ [
      "--prefix PATH : ${pkgs.lib.makeBinPath [ kindlegen ]}"
    ];
  });
in
{
  home = {
    file.".local/share/jdks/25".source = pkgs.jdk25;
    file.".local/share/jdks/21".source = pkgs.jdk21;

    packages = with pkgs; [
      # Desktop shell
      kitty # fallback terminal

      # Wayland utilities
      grim
      slurp
      swappy
      wl-clipboard
      pavucontrol

      # System tools
      fastfetch
      btop
      xclip
      xsel

      # Files and documents
      nautilus
      file-roller
      evince
      calibre
      loupe

      # Internet and communication
      inputs.zen-browser.packages.${pkgs.stdenv.hostPlatform.system}.zen-browser
      qbittorrent
      anki
      learnharness # AI tutor (AppImage, see let-binding)
      telegram-desktop
      thunderbird # email client
      inputs.claude-desktop-extra.packages.${pkgs.stdenv.hostPlatform.system}.claude-desktop-extra

      # Development adjacent
      unityhub
      mono # Unity/legacy .NET compatibility
      piWithNpm # pi-coding-agent from unstable (26.05 lags far behind); sets PI_SKIP_VERSION_CHECK=1, PI_TELEMETRY=0
      pkgsUnstable.claude-code # unstable: tracks upstream releases closely; wrapper sets DISABLE_AUTOUPDATER=1
      pkgsUnstable.codex # unstable, no self-update (check_for_update_on_startup = false)
      openspecNoTelemetry # spec-driven changes (openspec/); unstable only, not in 26.05; wrapper sets OPENSPEC_TELEMETRY=0
      mcp-nixos # NixOS/Home Manager option and package lookup for both agents
      bubblewrap # Claude Code sandbox (.claude/settings.json `sandbox`)
      socat # Claude Code sandbox network proxy
      kccWithKindlegen
      kindlegen # enables KCC MOBI conversion

      # Games
      (prismlauncher.override {
        jdks = [
          jdk25
          jdk21
          jdk8
        ]; # 17 GTNH не потрібна; 8 для старих паків
      })
    ];
  };
}
