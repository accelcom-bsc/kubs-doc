{
  description = "kubs documentation site (Hugo + Hextra)";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = { nixpkgs, ... }:
    let
      systems = [ "x86_64-linux" "aarch64-linux" "x86_64-darwin" "aarch64-darwin" ];
      forAll = f: nixpkgs.lib.genAttrs systems (s: f nixpkgs.legacyPackages.${s});
    in
    {
      # Hugo builds the site. Go fetches the Hextra theme as a Hugo module.
      devShells = forAll (pkgs: {
        default = pkgs.mkShell { packages = [ pkgs.hugo pkgs.go pkgs.git ]; };
      });
    };
}
