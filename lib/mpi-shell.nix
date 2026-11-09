# `nix develop .#mpi`: Open MPI with the Java bindings. A shell, not a home
# package: the override is in no binary cache, so in the home every nixpkgs
# update compiled it.
{ pkgs }:

let
  inherit (pkgs) jdk;

  # nixpkgs builds Open MPI without the Java bindings; enable them so that
  # `mpijavac` and `lib/mpi.jar` are available.
  openmpiJava = pkgs.openmpi.overrideAttrs (old: {
    pname = "openmpi-java";

    nativeBuildInputs = old.nativeBuildInputs ++ [ jdk ];

    configureFlags = old.configureFlags ++ [
      "--enable-mpi-java"
      "--with-jdk-dir=${jdk.home}"
    ];

    # Java bindings are not covered by the upstream test suite and slow it down.
    doCheck = false;

    # mpijavac is a Perl script installed with `#!/usr/bin/env perl`.
    postFixup = old.postFixup + ''
      substituteInPlace $out/bin/mpijavac.pl \
        --replace-fail "#!/usr/bin/env perl" "#!${pkgs.perl}/bin/perl"
    '';
  });
in
pkgs.mkShell {
  packages = [
    jdk
    openmpiJava
  ];

  JAVA_HOME = "${jdk.home}";
  MPI_JAR = "${openmpiJava}/lib/mpi.jar";
}
