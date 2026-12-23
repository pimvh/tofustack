{
  inputs = {
    nixpkgs.url = "https://channels.nixos.org/nixos-26.11/nixexprs.tar.xz";
    nixpkgs-unstable.url = "https://channels.nixos.org/nixos-unstable/nixexprs.tar.xz";
  };

  outputs =
    {
      self,
      nixpkgs,
      ...
    }@inputs:
    let
      forAllSystems = nixpkgs.lib.genAttrs [
        "aarch64-linux"
        "i686-linux"
        "x86_64-linux"
        "aarch64-darwin"
        "x86_64-darwin"
      ];

      # set of custom packages
      pkgsSet =
        { pkgs }:
        {
          # Custom packages, that can be defined similarly to ones from nixpkgs
          # You can build them using 'nix build .#example' or (legacy) 'nix-build -A example'
          terraform-graph-beautifier = pkgs.callPackage ./pkgs/terraform-graph-beautifier { };
        };

    in
    {
      # Your custom packages and modifications, exported as overlays
      overlays = {
        # This one brings our custom packages from the 'pkgs' directory
        additions = final: _prev: pkgsSet { pkgs = final; };

        # This one contains whatever you want to overlay
        # You can change versions, add patches, set compilation flags, anything really.
        # https://nixos.wiki/wiki/Overlays
        modifications = final: prev: {
          # example = prev.example.overrideAttrs (oldAttrs: rec {
          # ...
          # });
        };

        # When applied, the unstable nixpkgs set (declared in the flake inputs) will
        # be accessible through 'pkgs.unstable'
        stable-packages = final: _prev: {
          unstable = import inputs.nixpkgs-unstable {
            system = final.system;
            config.allowUnfree = true;
          };
        };
      };

      # Your custom packages
      # Acessible through 'nix build', 'nix shell', etc
      packages = forAllSystems (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
        in
        pkgsSet { inherit pkgs; }
      );

      formatter = forAllSystems (system: nixpkgs.legacyPackages.${system}.nixpkgs-fmt);

      # Devshell for bootstrapping
      # Acessible through 'nix develop' or 'nix-shell' (legacy)
      devShells = forAllSystems (
        system:
        let
          pkgs = import nixpkgs {
            inherit system;
            overlays = [
              self.overlays.additions
              self.overlays.modifications
              self.overlays.stable-packages
            ];
          };
        in
        {
          # default target, to run terraform
          default = pkgs.mkShellNoCC {
            nativeBuildInputs = [
            ];

            buildInputs = with pkgs; [
              opentofu
              terraform-graph-beautifier # package to generate graphs

              # shell utils
              fish
              just

              ripgrep
              # bws

              graphviz # dot graph
              python314 # Python for modules/github_description
              python314Packages.tabulate
            ];

            shellHook = ''
              alias terraform=tofu
            '';
          };

          # secondary target to encrypt secrets
          encryptSecret = pkgs.mkShellNoCC {
            nativeBuildInputs = [
            ];

            buildInputs = with pkgs; [
              python314
              python314Packages.pynacl
              python314Packages.pyhcl
            ];

            shellHook = ''
              vim .secret
              if [ ! -f .secret ]; then
                echo "No secret file found!"
                exit 1
              fi
              python3 scripts/encrypt_secret.py --help
            '';
          };
        }
      );
    };
}
