{
  description = "Relax, a developer JIT for Rust code";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      inherit (nixpkgs) lib;

      # The hosts the JIT builds for: its thread-local fast path has a reader only for Linux
      # x86-64 and Apple AArch64 (libs/relax/compiler/src/os/tls.rs refuses the others).
      systems = [
        "x86_64-linux"
        "aarch64-darwin"
      ];
      forAllSystems = f: lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});

      version = "0.1.0-unstable-${lib.substring 0 8 (self.lastModifiedDate or "19700101")}";

      # Only the paths the build reads, so README or website edits do not rebuild `relax`.
      src = lib.fileset.toSource {
        root = ./.;
        fileset = lib.fileset.unions [
          ./Cargo.toml
          ./libs
          ./platform
          ./tools
        ];
      };

      relax =
        {
          lib,
          stdenv,
          cargo,
          rustc,
          makeWrapper,
          openssl,
        }:
        # A plain derivation, not buildRustPackage: every dependency is a path inside this
        # repository and upstream tracks no Cargo.lock, so there is nothing to vendor.
        stdenv.mkDerivation {
          pname = "relax";
          inherit version src;

          strictDeps = true;
          nativeBuildInputs = [
            cargo
            rustc
            makeWrapper
          ];
          # makepad-network links libssl and libcrypto on Linux; macOS uses the system TLS stack.
          buildInputs = lib.optionals stdenv.hostPlatform.isLinux [ openssl ];

          # The workspace's release profile is incremental for edit loops; a package builds whole.
          env.CARGO_PROFILE_RELEASE_INCREMENTAL = "false";

          buildPhase = ''
            runHook preBuild
            export CARGO_HOME="$TMPDIR/cargo-home"
            cargo build --offline --release -j "$NIX_BUILD_CORES" -p relax-runner --bin relax
            runHook postBuild
          '';

          # Relax compiles its own core/alloc/std from source at run time; it needs no rustc or
          # rust-src. The binary looks for those sources next to the checkout it was built in,
          # which is gone after the build, so ship them and point RELAX_STD at them. The
          # binary embeds a digest of exactly these sources. An explicit RELAX_STD still wins.
          installPhase = ''
            runHook preInstall
            install -Dm755 target/release/relax "$out/bin/relax"
            mkdir -p "$out/share/relax"
            cp -r libs/relax/compiler/std "$out/share/relax/std"
            wrapProgram "$out/bin/relax" --set-default RELAX_STD "$out/share/relax/std"
            runHook postInstall
          '';
          # Keep the std sources byte for byte (std/bench/run.sh is executable); the wrapper
          # makeWrapper writes already has a store shebang.
          dontPatchShebangs = true;

          meta = {
            description = "Developer JIT that runs Rust packages from source without a build step";
            homepage = "https://github.com/makepad/relax";
            license = lib.licenses.mit;
            platforms = systems;
            mainProgram = "relax";
          };
        };
    in
    {
      overlays.default = final: _prev: { relax = final.callPackage relax { }; };

      packages = forAllSystems (pkgs: {
        relax = pkgs.callPackage relax { };
        default = self.packages.${pkgs.stdenv.hostPlatform.system}.relax;
      });

      apps = forAllSystems (pkgs: {
        default = {
          type = "app";
          program = lib.getExe self.packages.${pkgs.stdenv.hostPlatform.system}.relax;
          meta.description = "Run a Rust package with Relax";
        };
      });

      checks = forAllSystems (pkgs: {
        relax = self.packages.${pkgs.stdenv.hostPlatform.system}.relax;
      });

      # Hacking on Relax itself: the package's build inputs plus the usual Rust tools. A
      # `cargo build` from the checkout finds std in that checkout, so RELAX_STD stays unset.
      devShells = forAllSystems (pkgs: {
        default = pkgs.mkShell {
          inputsFrom = [ self.packages.${pkgs.stdenv.hostPlatform.system}.relax ];
          packages = [
            pkgs.clippy
            pkgs.rustfmt
            pkgs.rust-analyzer
            pkgs.git
          ];
          # rust-analyzer reads the rustc toolchain's std sources, not Relax's.
          RUST_SRC_PATH = "${pkgs.rustPlatform.rustLibSrc}";
        };
      });

      formatter = forAllSystems (pkgs: pkgs.nixfmt);
    };
}
