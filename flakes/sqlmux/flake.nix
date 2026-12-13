{
  description = "sqlmux terminal database client with DuckDB support";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
    duckdb = {
      url = "path:../duckdb";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { nixpkgs, duckdb, ... }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      libduckdb = duckdb.packages.${system}.libduckdb;
    in
    {
      packages.${system} = rec {
        default = sqlmux;

        sqlmux = pkgs.stdenvNoCC.mkDerivation rec {
          pname = "sqlmux";
          version = "0.12.0";

          src = pkgs.fetchurl {
            url = "https://github.com/kackerx/sqlmux/releases/download/v${version}/sqlmux_${version}_linux_amd64_duckdb.tar.gz";
            hash = "sha256-CtBCWcgR+EttPKC2qGoOzgqWjxVUiJo4DAH3Go53eWw=";
          };

          nativeBuildInputs = [ pkgs.patchelf pkgs.makeWrapper ];
          sourceRoot = ".";
          dontBuild = true;
          dontPatchELF = true;
          dontStrip = true;
          installPhase = ''
            runHook preInstall
            install -Dm755 sqlmux "$out/bin/sqlmux"
            # Adding an RPATH breaks this Go binary by moving its dynamic section.
            patchelf --set-interpreter "${pkgs.stdenv.cc.bintools.dynamicLinker}" "$out/bin/sqlmux"
            wrapProgram "$out/bin/sqlmux" --prefix LD_LIBRARY_PATH : "${libduckdb}/lib"
            runHook postInstall
          '';

          meta.mainProgram = "sqlmux";
        };
      };
    };
}
