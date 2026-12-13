{ pkgs, unstable, databasePackages, ... }:
# Daily workstation tools. Rust lives in the flake's optional dev shell.
{
  home.packages = with pkgs; [
    # --- Language toolchains ---
    go # Go toolchain — gopls / delve / golangci-lint all need it at runtime
    uv # Python env/package manager
    gcc # C compiler (also builds nvim's tree-sitter parsers / native plugins)
    gnumake
    nodejs_22
    bun

    # --- Dual-use linters / formatters / debuggers ---
    # Real CLIs you can invoke directly; nvim (conform/nvim-lint/nvim-dap) also
    # calls them from PATH. Their LSP wrappers live in ./nvim-tools.nix.
    ruff # Python linter/formatter
    prettier # JS/TS/web formatter
    nixfmt # Nix formatter, official RFC style (conform `nix = nixfmt`)
    golangci-lint # Go meta-linter (golangci-lint-langserver wraps this)
    delve # Go debugger (dlv)

    # --- AI / sandboxing ---
    unstable.claude-code # Claude Code CLI (unfree; unstable = frequent releases)
    bubblewrap # bwrap unprivileged sandboxing

    # --- Services and APIs ---
    lazydocker
    lnav
    posting
    xh
    yq-go

    # --- Databases and data exploration ---
    postgresql # psql client for the per-project docker postgres
    databasePackages.duckdb
    databasePackages.sqlmux
    visidata # vd
    xan

    # --- General CLI utilities ---
    nix-tree
    psmisc # fuser (port cleanup in make dev / worktree-teardown)
    gh # GitHub CLI
    tldr # concise command examples
    fastfetch # system info
    duf # friendly disk-usage viewer
    unrar # RAR extraction (unfree)
    cmake # build system (some projects / nvim plugins need it)
    aspell # spell checker
    aspellDicts.en # English dictionary for aspell
  ];
}
