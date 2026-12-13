{ config, pkgs, ... }:
{
  # Keep live editing and lazy.nvim's writable lockfile.
  xdg.configFile."nvim".source =
    config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/nixos-config/home/nvim";

  # tsserver needs the directory containing node_modules/@vue/typescript-plugin.
  home.sessionVariables = {
    VUE_LANGUAGE_SERVER_ROOT = "${pkgs.vue-language-server}/lib/language-tools/packages/language-server";
    TYPESCRIPT_SDK = "${pkgs.typescript}/lib/node_modules/typescript/lib";
  };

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
    (python3.withPackages (ps: [ ps.debugpy ]))  # adapter independent of the debuggee

    trash-cli # Snacks Explorer: recoverable deletions

    # --- tree-sitter CLI (builds nvim-treesitter parsers; needs gcc from ./dev.nix) ---
    tree-sitter
  ];
}
