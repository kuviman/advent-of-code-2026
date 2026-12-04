{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    kast.url = "git+https://github.com/kast-lang/kast?ref=self-host&submodules=1";
    ante.url = "git+https://github.com/jfecher/ante?submodules=1";
  };

  outputs = inputs:
    let
      system = "x86_64-linux";
      pkgs = import inputs.nixpkgs { inherit system; };
    in
    {
      devShells.${system}.default = pkgs.mkShell {
        packages = with pkgs; [
          lean
          clang
          inputs.kast.packages.${system}.default
          inputs.ante.packages.${system}.ante
          inputs.ante.packages.${system}.ante-ls
          racket
        ];
      };
    };
}
