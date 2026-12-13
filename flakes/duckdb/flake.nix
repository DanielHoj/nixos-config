{
  description = "DuckDB CLI and shared library";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";

  outputs = { nixpkgs, ... }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      version = "2.0.1";
      release = "https://github.com/duckdb/duckdb/releases/download/v${version}";
    in
    {
      packages.${system} = rec {
        default = duckdb;

        duckdb = pkgs.stdenvNoCC.mkDerivation {
          pname = "duckdb";
          inherit version;

          src = pkgs.fetchurl {
            url = "${release}/duckdb-cli-linux-amd64.tar.gz";
            hash = "sha256-tnYmi+TTnk5BqQRELJeWyZFOZFzAhcdQXwSPLJkrXso=";
          };

          nativeBuildInputs = [ pkgs.autoPatchelfHook ];
          buildInputs = [ pkgs.stdenv.cc.cc.lib ];
          sourceRoot = ".";
          dontBuild = true;
          installPhase = ''
            runHook preInstall
            install -Dm755 duckdb "$out/bin/duckdb"
            runHook postInstall
          '';

          meta.mainProgram = "duckdb";
        };

        libduckdb = pkgs.stdenvNoCC.mkDerivation {
          pname = "libduckdb";
          inherit version;

          src = pkgs.fetchurl {
            url = "${release}/duckdb-shared-libs-linux-amd64.tar.gz";
            hash = "sha256-4lUCYS/tUzokO2HyOipXTarQMOfoiQYiKl8Ksw0Gdp4=";
          };

          nativeBuildInputs = [ pkgs.autoPatchelfHook ];
          buildInputs = [ pkgs.stdenv.cc.cc.lib ];
          sourceRoot = ".";
          dontBuild = true;
          installPhase = ''
            runHook preInstall
            install -Dm755 libduckdb.so "$out/lib/libduckdb.so"
            runHook postInstall
          '';
        };
      };
    };
}
