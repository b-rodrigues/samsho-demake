{
  description = "samsho-demake — Samurai Shodown (2019) demake on Ikemen GO";

  # Pinned to a revision of nixpkgs-unstable in flake.lock; that lock file is
  # the actual toolchain pin. Bumping it is a deliberate, reviewable change.
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

  outputs = { self, nixpkgs }:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs { inherit system; };
      inherit (pkgs) lib;

      # ---------------------------------------------------------------------
      # Engine pin: upstream release artifact, fixed tag + fixed content hash.
      #
      # The hash below is the sha256 published in the v1.0.0 release's own
      # SHA256SUMS.txt, so the artifact is verified against upstream rather
      # than trusted because it downloaded. See README "Why a pinned release
      # artifact instead of a source build".
      # ---------------------------------------------------------------------
      ikemenVersion = "1.0.0";

      ikemenRelease = pkgs.fetchurl {
        url = "https://github.com/ikemen-engine/Ikemen-GO/releases/download/v${ikemenVersion}/Ikemen_GO-v${ikemenVersion}-linux.zip";
        hash = "sha256-zFM8Giq4TWPL+RJtncs/LcwaQcYgby2kGbDJEITxk+Q=";
        name = "Ikemen_GO-v${ikemenVersion}-linux.zip";
      };

      ikemen = pkgs.stdenv.mkDerivation {
        pname = "ikemen-go";
        version = ikemenVersion;
        src = ikemenRelease;

        nativeBuildInputs = [
          pkgs.unzip
          pkgs.autoPatchelfHook
          pkgs.makeWrapper
        ];

        # Upstream's Linux binary is dynamically linked against ffmpeg 7,
        # libxmp, SDL2, GL and GTK3 (its own file open dialog).
        buildInputs = [
          pkgs.SDL2
          pkgs.libxmp
          pkgs.ffmpeg_7
          pkgs.libGL
          pkgs.libX11
          pkgs.gtk3
          pkgs.libxkbcommon
          pkgs.wayland
          pkgs.libxxf86vm
          pkgs.stdenv.cc.cc.lib
        ];

        dontConfigure = true;
        dontBuild = true;
        dontUnpack = true; # the archive has no single root directory
        dontStrip = true;  # upstream ships a stripped binary; stripping again is pointless

        installPhase = ''
          runHook preInstall
          mkdir -p $out/share/ikemen-go
          unzip -q "$src" -d $out/share/ikemen-go
          chmod +x $out/share/ikemen-go/Ikemen_GO_Linux
          mkdir -p $out/bin
          makeWrapper $out/share/ikemen-go/Ikemen_GO_Linux $out/bin/ikemen-go
          runHook postInstall
        '';

        meta = {
          description = "Ikemen GO ${ikemenVersion} — open source fighting game engine (M.U.G.E.N compatible)";
          homepage = "https://github.com/ikemen-engine/Ikemen-GO";
          license = lib.licenses.mit;
          platforms = [ "x86_64-linux" ];
          mainProgram = "ikemen-go";
        };
      };

      # One-line launch: engine from the store, content from the working tree.
      runner = pkgs.writeShellScript "samsho-demake-run" ''
        export IKEMEN_ENGINE=${ikemen}
        export GAME_DIR="''${GAME_DIR:-$PWD/game}"
        export PYTHON=${pkgs.python3}/bin/python3
        exec ${pkgs.bash}/bin/bash ${self}/scripts/run.sh "$@"
      '';
    in
    {
      packages.${system} = {
        default = ikemen;
        engine = ikemen;
      };

      apps.${system}.default = {
        type = "app";
        program = "${runner}";
        meta.description = "Run Ikemen GO against the game/ content in this repo";
      };

      checks.${system}.engine = ikemen;

      devShells.${system}.default = pkgs.mkShell {
        packages = [
          # Toolchain pinned for engine work: Ikemen GO v1.0.0 declares go 1.27.
          pkgs.go_1_27
          pkgs.gcc
          pkgs.pkg-config
          pkgs.nasm
          pkgs.yasm

          # Libraries the engine links against, for building from source.
          pkgs.SDL2
          pkgs.libxmp
          pkgs.ffmpeg_7
          pkgs.libGL
          pkgs.libX11
          pkgs.gtk3

          # Repo tooling.
          pkgs.git
          pkgs.gnumake
          pkgs.unzip
          pkgs.python3

          # The pinned engine itself.
          ikemen
        ];

        shellHook = ''
          export IKEMEN_ENGINE=${ikemen}
          export IKEMEN_GO_VERSION=${ikemenVersion}
          echo "samsho-demake dev shell"
          echo "  engine : $IKEMEN_ENGINE/share/ikemen-go (Ikemen GO $IKEMEN_GO_VERSION)"
          echo "  go     : $(go version 2>/dev/null || echo 'go 1.27')"
          echo "  build  : make build   (nix build .#engine)"
          echo "  run    : make run     (./scripts/run.sh)"
        '';
      };

      formatter.${system} = pkgs.nixfmt-rfc-style;
    };
}
