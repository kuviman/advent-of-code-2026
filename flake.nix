{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    kast.url = "git+https://github.com/kast-lang/kast?ref=self-host&submodules=1";
    ante.url = "git+https://github.com/jfecher/ante?submodules=1";
    futhark.url = "github:diku-dk/futhark";
    kav.url = "git+https://srcdump.net/shrub/kav.git";
    # kav.url = "git+file:///home/kuviman/projects/kav";
    kav.flake = false;
  };

  outputs = inputs:
    let
      system = "x86_64-linux";
      pkgs = import inputs.nixpkgs { inherit system; };
      kav = pkgs.stdenv.mkDerivation {
        name = "kav";
        src = inputs.kav;
        patches = [ ./kav.patch ];
        buildInputs = with pkgs; [
          re2c
          qbe
        ];
      };
    in
    {
      devShells.${system}.default = pkgs.mkShell {
        packages = with pkgs; [
          lean
          clang-tools
          inputs.futhark.packages.${system}.default
          inputs.kast.packages.${system}.default
          inputs.ante.packages.${system}.ante
          inputs.ante.packages.${system}.ante-ls
          racket
          kav
          (pkgs.writeShellScriptBin "qbe" ''
            sed 's/extern //g' | ${pkgs.qbe}/bin/qbe
          '')
          scala
          metals
          asm-lsp
          gdb
          nasm
          nasmfmt
          wasmtime
          wasm-tools
          wasm-language-tools
          wabt
          rustc
          rust-analyzer
          rustfmt
          cargo
          flix
        ];
        KAVPATH = "${kav}/lib/kav";
      };
    };
}
