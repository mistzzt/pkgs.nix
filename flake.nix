{
  description = "Custom package repository with auto-updates";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    systems.url = "github:nix-systems/default";
    # Not following our nixpkgs keeps their build recipes tested and their cache usable.
    llm-agents.url = "github:numtide/llm-agents.nix";
  };

  outputs = {
    self,
    nixpkgs,
    systems,
    llm-agents,
  }: let
    forAllSystems = nixpkgs.lib.genAttrs (import systems);

    pkgsFor = system:
      import nixpkgs {
        inherit system;
        config.allowUnfree = true;
      };
  in {
    packages = forAllSystems (system: let
      pkgs = pkgsFor system;
    in
      import ./packages {inherit pkgs llm-agents;});

    overlays.default = final: prev:
      import ./packages {
        pkgs = prev;
        inherit llm-agents;
      };
  };
}
