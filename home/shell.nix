{
  config,
  lib,
  pkgs,
  unstable,
  ...
}:
# Interactive workstation shell.
let
  # The proxy hook is static for this Atuin version. Generate it once rather
  # than launching an extra Atuin process on each side of the proxy.
  proxyInit = pkgs.runCommandLocal "atuin-pty-proxy.zsh" { } ''
    HOME="$TMPDIR" ${lib.getExe unstable.atuin} pty-proxy init zsh > "$out"
    ${lib.getExe pkgs.zsh} -n "$out"
  '';
in
{
  programs.zsh = {
    enableCompletion = true;
    autosuggestion = {
      enable = true;
      # Fall back to tab-completion suggestions when history has no match.
      strategy = [
        "history"
        "completion"
      ];
    };
    syntaxHighlighting.enable = true;
    historySubstringSearch = {
      enable = true;
      # Emacs/vi-friendly cycling that doesn't fight Atuin's arrow-key binding.
      searchUpKey = "^P";
      searchDownKey = "^N";
    };
    defaultKeymap = "viins"; # bindkey -v

    # Tab-triggered fuzzy completion popup (real completions, not history).
    plugins = [
      {
        name = "fzf-tab";
        src = pkgs.zsh-fzf-tab;
        file = "share/fzf-tab/fzf-tab.plugin.zsh";
      }
    ];
    history = {
      size = 50000;
      save = 50000;
      ignoreDups = true;
      share = true;
    };

    shellAliases = {
      # editor / venv
      vim = "nvim";
      vi = "nvim";
      av = "source .venv/bin/activate";
      # eza
      ls = "eza --color=auto";
      ll = "eza --color=auto -l";
      la = "eza --color=auto -la";
      # git
      gs = "git status";
      ga = "git add";
      gc = "git commit -m";
      gp = "git push";
      gpl = "git pull";
      gb = "git branch";
      gco = "git checkout";
      gm = "git merge";
      gr = "git rebase";
      gl = "git log --oneline --graph --decorate --color=always";
      gst = "git stash";
      gapply = "git stash apply";
      gd = "git diff";
      gt = "git tag";
      gf = "git fetch";
      grs = "git reset";
      gshow = "git show";
      fu = "fuck";
    };

    initContent = lib.mkMerge [
      (lib.mkOrder 500 ''
        # Atuin output capture: pty-proxy must init before `atuin init zsh`
        # (emitted by programs.atuin at priority 1000).
        source ${proxyInit}
      '')
      (lib.mkOrder 1000 ''
      # --- fzf-tab: Tab opens an fzf popup of completions ------------------
      # Group headers + colored filenames in the popup.
      zstyle ':completion:*:descriptions' format '[%d]'
      zstyle ':completion:*' list-colors ''${(s.:.)LS_COLORS}
      # fzf-tab needs zsh's own menu off so it can capture the completions.
      zstyle ':completion:*' menu no
      # Don't sort git-checkout refs (keep branch/tag order meaningful).
      zstyle ':completion:*:git-checkout:*' sort false
      # Preview a directory's contents when completing `cd`.
      zstyle ':fzf-tab:complete:cd:*' fzf-preview 'eza -1 --color=always $realpath'
      # `<` / `>` jump between completion groups in the popup.
      zstyle ':fzf-tab:*' switch-group '<' '>'
      # --------------------------------------------------------------------

      # clipboard aliases (Wayland)
      if command -v wl-copy &> /dev/null; then
        alias pbcopy="wl-copy"
        alias pbpaste="wl-paste"
      fi

      # accept autosuggestion with Ctrl-f ("forward").
      # NOT Ctrl-l: tmux's vim-tmux-navigator grabs C-hjkl for pane movement.
      bindkey '^f' autosuggest-accept

      # yazi wrapper that cd's to the last visited directory
      function y() {
        local tmp="$(mktemp -t "yazi-cwd.XXXXXX")"
        yazi "$@" --cwd-file="$tmp"
        if cwd="$(cat -- "$tmp")" && [ -n "$cwd" ] && [ "$cwd" != "$PWD" ]; then
          cd -- "$cwd"
        fi
        rm -f -- "$tmp"
      }

      # vi-mode clipboard integration: y* copies to, p/P pastes from wl-clipboard
      if command -v wl-copy &>/dev/null; then
        vi-yank-clip() { zle vi-yank; printf '%s' "$CUTBUFFER" | wl-copy; }
        vi-yank-eol-clip() { zle vi-yank-eol; printf '%s' "$CUTBUFFER" | wl-copy; }
        vi-put-after-clip() { CUTBUFFER="$(wl-paste --no-newline 2>/dev/null)"; zle vi-put-after; }
        vi-put-before-clip() { CUTBUFFER="$(wl-paste --no-newline 2>/dev/null)"; zle vi-put-before; }
        zle -N vi-yank-clip
        zle -N vi-yank-eol-clip
        zle -N vi-put-after-clip
        zle -N vi-put-before-clip
        bindkey -M vicmd 'y' vi-yank-clip
        bindkey -M vicmd 'Y' vi-yank-eol-clip
        bindkey -M vicmd 'p' vi-put-after-clip
        bindkey -M vicmd 'P' vi-put-before-clip
      fi
      '')
    ];
  };

  programs.atuin = {
    enable = true;
    enableZshIntegration = true;
    # Output capture (atuin >= 18.17): pty-proxy + daemon expose captured
    # command output to the MCP server / pi extension.
    package = unstable.atuin;
    daemon.enable = true;
    settings = {
      enter_accept = true;
      sync.records = true;
    };
  };

  # Per-project dev shells: `.envrc` with `use flake` auto-loads on cd.
  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };

  programs.bat.enable = true;
  programs.fzf.fileWidgetOptions = [
    "--preview 'if [ -d {} ]; then eza --color=always -- {}; else bat --color=always --paging=never --line-range=:300 -- {}; fi'"
  ];

  programs.delta = {
    enable = true;
    enableGitIntegration = true;
  };
  programs.lazygit.enable = true;
  programs.pay-respects = {
    enable = true;
    options = [ "--alias" "fuck" ];
  };

  home.sessionVariables = {
    NODE_OPTIONS = "--no-network-family-autoselection";
    # Global npm installs land in a user-writable prefix so `npm i -g` works on
    # NixOS (for tools not in nixpkgs, e.g. pi's ecosystem plugins: pi-vim,
    # pi-subagents, pi-memory, pi-mcp-adapter, pi-observational-memory).
    NPM_CONFIG_PREFIX = "${config.home.homeDirectory}/.npm-global";
  };
  home.sessionPath = [
    "${config.home.homeDirectory}/.opencode/bin"
    "${config.home.homeDirectory}/.npm-global/bin"
  ];

  home.packages = [ pkgs.dust unstable.rtk ];
}
