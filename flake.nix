{
  inputs = {
    naersk.url = "github:nix-community/naersk/master";
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    rust-overlay.url = "github:oxalica/rust-overlay";
    utils.url = "github:numtide/flake-utils";

    spade = {
      url = "gitlab:spade-lang/spade";
      flake = false;
    };
  };

  outputs =
    {
      nixpkgs,
      rust-overlay,
      utils,
      naersk,
      spade,
      ...
    }:
    utils.lib.eachDefaultSystem (
      system:
      let
        overlays = [ (import rust-overlay) ];
        pkgs = import nixpkgs { inherit system overlays; };
        toolchain = pkgs.rust-bin.fromRustupToolchainFile ./rust-toolchain.toml;
        naersk-lib = pkgs.callPackage naersk {
          cargo = toolchain;
          rustc = toolchain;
        };
        spade-pkg = with pkgs; (naersk-lib.buildPackage {
          pname = "spade";
          src = symlinkJoin {
            name = "spade-src-patched";
            paths = [ spade ];
            postBuild = ''
              mv $out/Cargo.lock $out/Cargo.lock.old
              mv $out/Cargo.toml $out/Cargo.toml.old
              ${yq}/bin/tomlq -t 'del(.package[]|select(.name == "surfer-translation-types" or .name == "spade-surfer-plugin"))' $out/Cargo.lock.old > $out/Cargo.lock
              ${yq}/bin/tomlq -t '.workspace.exclude = ["spade-surfer-plugin"]' $out/Cargo.toml.old > $out/Cargo.toml
            '';
          };
          buildInputs = [ openssl ] ++ lib.optionals stdenv.hostPlatform.isDarwin [ python312 ];
          NIX_CFLAGS_LINK = lib.optionalString stdenv.hostPlatform.isDarwin "-L${python312}/lib/python3.12/config-3.12-darwin -lpython3.12";
        });
        fake-spade = pkgs.symlinkJoin {
            name = "fake-spade";
            paths = [ spade ];
            postBuild = ''
              mkdir -p $out/target/release
              ln -s ${spade-pkg}/bin/spade $out/target/release/spade
            '';
          };
        swim-patched = with pkgs; (writeShellScriptBin "swim" ''
          export PATH=${pkgs.writeShellScriptBin "cargo" "exit 0"}/bin:$PATH
          exec ${swim}/bin/swim --override-compiler ${fake-spade} "$@"
        '');
      in
      rec {
        defaultPackage = pkgs.writeShellScriptBin "test" ''
          ${packages.tests}/bin/dsd
          ${pkgs.surfer}/bin/surfer "$1.vcd"
        '';
        packages.tests = naersk-lib.buildPackage {
          src = ./.;
          overrideMain = p: {
            SPADE_SV = packages.spade;
          } // p;
        };
        packages.spade = with pkgs; stdenv.mkDerivation {
          name = "spade.sv";
          src = ./.;
          buildPhase = ''
            ${swim-patched}/bin/swim build
          '';
          installPhase = ''
            cp build/spade.sv $out
          '';
        };
        devShell =
          with pkgs;
          mkShell {
            buildInputs = [
              toolchain
              verilator
              spade-pkg
              swim-patched
            ];
            RUST_SRC_PATH = "${toolchain.availableComponents.rust-src}/lib/rustlib/src/rust/library";
            SPADE_SV = packages.spade;
          };
      }
    );
}
