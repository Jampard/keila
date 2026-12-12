{
  description = "Keila: the deployed release (packages.<linux>.keila) and its image";

  inputs = {
    # Pinned to the rev eklipsetech/toolchain locks (the update workflow syncs it, nixpkgs-matches-toolchain guards it).
    nixpkgs.url = "github:NixOS/nixpkgs/478c8314389ef60a6286b825d8ab363ab62f73bd";
    flake-utils.url = "github:numtide/flake-utils";
    systems.url = "github:nix-systems/default";
  };

  outputs =
    {
      self,
      nixpkgs,
      flake-utils,
      systems,
      ...
    }:
    {
      # The consumer (endo services/keila) declares services.keila.package; this only sets it.
      nixosModules.keila =
        { lib, pkgs, ... }:
        {
          services.keila.package = lib.mkDefault self.packages.${pkgs.stdenv.hostPlatform.system}.keila;
        };
      nixosModules.default = self.nixosModules.keila;
    }
    // flake-utils.lib.eachSystem (import systems) (
      system:
      let
        pkgs = nixpkgs.legacyPackages.${system};
        # nixpkgs moved elixir/erlang/hex from mixRelease/fetchMixDeps call args to
        # callPackage-scope params; overrideScope sets them instead. beam_minimal: no wx, so no webkitgtk/libsoup.
        scopedBeam = pkgs.beam_minimal.packages.erlang_29.overrideScope (final: prev: { elixir = prev.elixir_1_20; });
        beam = scopedBeam // {
          mixRelease =
            args:
            scopedBeam.mixRelease (
              removeAttrs args [
                "elixir"
                "erlang"
                "hex"
                "forceGitDeps"
              ]
              // {
                env = (args.env or { }) // {
                  forceGitDeps = "1";
                };
                postPatch = (args.postPatch or "") + ''
                  export stdenv="${pkgs.stdenv}"
                '';
              }
            );
          fetchMixDeps =
            args:
            scopedBeam.fetchMixDeps (
              removeAttrs args [
                "elixir"
                "hex"
              ]
            );
        };

        image = import ./nix/image.nix {
          # editorjs (git dep) needs fetcherVersion 2 under newer nixpkgs' fetchNpmDeps.
          pkgs = pkgs // {
            fetchNpmDeps = args: pkgs.fetchNpmDeps (args // { npmDepsFetcherVersion = 2; });
          };
          inherit beam;
          sourceUrl = "https://github.com/Jampard/keila";
          revision = self.rev or null;
        };
      in
      {
        packages = nixpkgs.lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
          inherit (image) keila image;
          default = image.image;
        };
        checks = {
          public-inputs = import ./nix/public-inputs.nix {
            inherit pkgs;
            locks = [
              ./flake.lock
              ./dev/flake.lock
            ];
          };
        }
        // nixpkgs.lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
          inherit (image) test;
          release = image.keila;
          smoke = import ./nix/smoke-test.nix {
            inherit pkgs;
            module = self.nixosModules.keila;
          };
        };
      }
    );
}
