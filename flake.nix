{
  inputs = {
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";

    rust-overlay = {
      url = "github:oxalica/rust-overlay";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };

  };

  outputs =
    {
      nixpkgs-unstable,
      rust-overlay,
      ...
    }:
    let
      devSystems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      forAllDevSystems = nixpkgs-unstable.lib.genAttrs devSystems;
    in
    {
      devShells = forAllDevSystems (
        system:
        let
          pkgs = import nixpkgs-unstable {
            inherit system;
            overlays = [ (import rust-overlay) ];
          };
          rustToolchain = pkgs.rust-bin.fromRustupToolchainFile ./rust-toolchain.toml;
        in
        {
          default = pkgs.mkShell {
            nativeBuildInputs = with pkgs; [
              pkg-config
              bun
              nodejs
              zig
              clang
              lld
              cargo-xwin
              cargo-zigbuild
              curl
              zstd
              sqlx-cli
              protobuf
              mdbook
              just
            ];

            buildInputs = with pkgs; [
              rustToolchain
              openssl
            ];

            env.LD_LIBRARY_PATH = pkgs.lib.makeLibraryPath [
              pkgs.stdenv.cc.cc.lib
            ];
          };
        }
      );

    };
}
