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
      self,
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

      overlays.default =
        final: prev:
        let
          unstablePkgs = import nixpkgs-unstable {
            localSystem = final.stdenv.buildPlatform.system;
            crossSystem = final.stdenv.hostPlatform.system;
          };

          rawRev = self.rev or self.dirtyRev or "unknown-build";
          gitHash = if rawRev == "unknown-build" then rawRev else builtins.substring 0 12 rawRev;
        in
        {
          website = unstablePkgs.callPackage ./frontend/website {
            inherit gitHash;
          };
        };

      packages = nixpkgs-unstable.lib.recursiveUpdate (forAllDevSystems (
        system:
        let
          pkgs = import nixpkgs-unstable {
            inherit system;
            overlays = [ self.overlays.default ];
          };
        in
        {
          inherit (pkgs) website;
          default = pkgs.website;
        }
      )) { };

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
