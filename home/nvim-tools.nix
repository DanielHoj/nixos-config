{ config, pkgs, ... }:
{
  # Keep live editing and lazy.nvim's writable lockfile.
  xdg.configFile."nvim".source =
    config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/nixos-config/home/nvim";

  # Vue prefers the project's TypeScript version and otherwise uses this SDK.
  home.sessionVariables.TYPESCRIPT_SDK = "${pkgs.typescript}/lib/node_modules/typescript/lib";

  home.packages = with pkgs; [
    basedpyright
    gopls
    golangci-lint-langserver   # wraps golangci-lint (CLI in ./dev.nix)
    lua-language-server
    typescript-language-server
    vue-language-server
    nixd                       # Nix LSP (flake/NixOS-options aware)

    # --- DAP adapters ---
    vscode-js-debug                              # frontend JS/TS
    (python3.withPackages (ps: [ ps.debugpy ]))  # Python fallback adapter

    # --- tree-sitter CLI (builds nvim-treesitter parsers; needs gcc from ./dev.nix) ---
    tree-sitter
  ];
}
