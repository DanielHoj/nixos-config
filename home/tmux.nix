{ config, pkgs, lib, ... }:
# tmux ported from ~/dotfiles/tmux/.tmux.conf into native HM.
# Status-bar colors come from Stylix (targets.tmux). Plugins not in nixpkgs
# (ukiyo theme, tmux-line-numbers, agent-indicator) are dropped; ukiyo is
# replaced by the Stylix theme. (Kept Stylix-independent so this module works in
# the headless `base` home profile too — the two pane-border colours below are
# hardcoded kanagawa values rather than pulled from the Stylix palette.)
let
  # With Atuin output capture, tmux sees the proxy instead of the foreground
  # command. Check the inner shell's foreground job so a stale title is ignored.
  isAtuinOpenCode = pkgs.writeShellScript "tmux-is-atuin-opencode" ''
    [[ "$1" == "atuin" ]] || exit 1
    pane_pid=$(tmux display-message -p -t "$2" '#{pane_pid}') || exit 1
    shell_pid=$(${pkgs.procps}/bin/pgrep -P "$pane_pid" -x zsh) || exit 1
    ${pkgs.procps}/bin/ps --ppid "$shell_pid" -o pgid=,tpgid=,comm= |
      ${pkgs.gawk}/bin/awk '$1 == $2 && $3 == "opencode" { found = 1 } END { exit !found }'
  '';

  opencodeSessions = pkgs.tmuxPlugins.mkTmuxPlugin {
    pluginName = "opencode-sessions";
    version = "unstable-2026-04-28";
    rtpFilePath = "opencode-sessions.tmux";
    src = pkgs.fetchFromGitHub {
      owner = "guysoft";
      repo = "tmux-resurrect-opencode-sessions";
      rev = "350fb7f748adc3b0571ea62dab79ffc40ebec5e7";
      hash = "sha256-41yxfs+2TixSQAEjMTuFjrhiGxGDOYhI5YQBPD6OwoQ=";
    };
    postPatch = ''
      tableSetup=$(cat <<'EOF'
      # Prefer the V2 table when present; older OpenCode installs use session.
      session_table=$(sqlite3 -readonly "$OPENCODE_DB" \
        "SELECT name FROM sqlite_schema WHERE type = 'table' AND name IN ('session_v2', 'session') ORDER BY name DESC LIMIT 1;") || exit 0
      [ -n "$session_table" ] || exit 0

      # --- Helper functions ---
      EOF
      )
      substituteInPlace scripts/post_save_hook.sh \
        --replace-fail '[[ "$pane_cmd" == "opencode" ]] && [[ "$pane_title" == "OC | "* ]]' \
          '[[ "$pane_title" == "OC | "* ]] && { [[ "$pane_cmd" == "opencode" ]] || ${isAtuinOpenCode} "$pane_cmd" "=$sess_name:$win_idx.$pane_idx"; }' \
        --replace-fail '# --- Helper functions ---' "$tableSetup" \
        --replace-fail 'sqlite3 "$OPENCODE_DB" \' 'sqlite3 -readonly "$OPENCODE_DB" \' \
        --replace-fail 'FROM session WHERE' 'FROM $session_table WHERE'
    '';
  };
in
{
  programs.tmux = {
    enable = true;
    baseIndex = 1;
    keyMode = "vi";
    mouse = true;
    terminal = "tmux-256color";
    escapeTime = 0;
    historyLimit = 50000;

    plugins = with pkgs.tmuxPlugins; [
      vim-tmux-navigator
      yank
      tmux-which-key
      {
        plugin = fingers;
        extraConfig = ''
          set -g @fingers-key J
          set -g @fingers-copy-command 'wl-copy'
          set -g @fingers-compact-hints 0
        '';
      }
      {
        plugin = resurrect;
        extraConfig = ''
          set -g @resurrect-processes '~pi'
          set -g @resurrect-strategy-nvim 'session'
          set -g @resurrect-capture-pane-contents 'on'
        '';
      }
      opencodeSessions
      {
        plugin = continuum;
        extraConfig = ''
          set -g @continuum-restore 'on'
          set -g @continuum-save-interval '10'
        '';
      }
    ];

    extraConfig = ''
      # Window / pane numbering
      setw -g pane-base-index 1
      set -g renumber-windows on
      # Atuin's output-capture pty-proxy is the process tmux sees for every
      # shell pane. Use the terminal title in that case, so app/shell titles
      # remain useful instead of every window being named "atuin".
      set -g automatic-rename-format '#{?pane_in_mode,[tmux],#{?#{==:#{pane_current_command},atuin},#{pane_title},#{pane_current_command}}}#{?pane_dead,[dead],}'

      # Copy mode (vi) -> Wayland clipboard
      bind-key -T copy-mode-vi v send-keys -X begin-selection
      bind-key -T copy-mode-vi C-v send-keys -X rectangle-toggle
      bind-key -T copy-mode-vi y send-keys -X copy-pipe-and-cancel "wl-copy"
      bind-key -T copy-mode-vi MouseDragEnd1Pane send-keys -X copy-pipe-and-cancel "wl-copy"

      # Status bar at the BOTTOM. With pane-border-status on, a status bar at the
      # top triggers a tmux rendering bug (tmux#2493) where pane borders draw as
      # broken/dotted lines that don't join at corners. Bottom status fixes it.
      set-option -g status-position bottom
      set -g status-left-length 100
      set -g status-right-length 100

      # Show current command in pane border
      set -g pane-border-status top
      set -g pane-border-format "#{pane_index} #{pane_current_command}"
      # `pane-border-indicators colour` (the default for 2 panes) colours only
      # HALF the shared divider to point at the active pane — reads as a glitch.
      # Turn it off; distinguish the active pane by a clear accent border instead.
      set -g pane-border-indicators off
      set -g pane-active-border-style "fg=#7e9cd8"   # kanagawa crystalBlue
      set -g pane-border-style "fg=#54546d"          # kanagawa sumiInk4 (dim)

      # Terminal / color / nvim integration
      set -ga terminal-overrides ",*256col*:Tc"
      set -ga terminal-overrides ",xterm-256color:RGB"
      set -g focus-events on
      set -g extended-keys on
      set -g extended-keys-format csi-u

      # Splits open in the same directory
      bind | split-window -h -c "#{pane_current_path}"
      bind - split-window -v -c "#{pane_current_path}"

      # Pane navigation is Ctrl+hjkl via vim-tmux-navigator (integrates with nvim).
      # (Alt+hjkl pane-nav removed by request.)

      # Window switching (Alt+number)
      bind -n M-1 select-window -t 1
      bind -n M-2 select-window -t 2
      bind -n M-3 select-window -t 3
      bind -n M-4 select-window -t 4
      bind -n M-5 select-window -t 5

      # Resize panes with prefix + hjkl
      bind h resize-pane -L 5
      bind j resize-pane -D 5
      bind k resize-pane -U 5
      bind l resize-pane -R 5

      # Swap panes
      bind > swap-pane -D
      bind < swap-pane -U

      # Synchronize panes
      bind S setw synchronize-panes

      # Reload config (HM path)
      bind r source-file ~/.config/tmux/tmux.conf \; display "Config reloaded!"

      # Kill session/window/pane
      bind X confirm-before -p "kill-session #S? (y/n)" kill-session
      bind x kill-pane

      # Break pane to new window
      bind b break-pane -d

      # Last session
      bind L switch-client -l

      # Layouts
      bind M-1 select-layout even-horizontal
      bind M-2 select-layout even-vertical
      bind M-3 select-layout main-horizontal
      bind M-4 select-layout main-vertical
      bind M-5 select-layout tiled

      # Preset layouts
      bind D split-window -h -p 30 -c "#{pane_current_path}" \; select-pane -L
      bind T split-window -h -p 50 -c "#{pane_current_path}" \; split-window -v -p 50 -c "#{pane_current_path}" \; select-pane -L
      bind M split-window -h -c "#{pane_current_path}" \; split-window -v -c "#{pane_current_path}" \; select-pane -L \; split-window -v -c "#{pane_current_path}" \; select-layout tiled

      # Popups
      bind g display-popup -E -w 95% -h 95% "lazygit"
      bind H display-popup -E -w 95% -h 95% "btop || htop"
      bind t display-popup -E -w 80% -h 80%

      # sesh session manager
      bind-key "s" run-shell "sesh connect \"$(
          sesh list | fzf-tmux -p 55%,60% \
              --no-sort --ansi --border-label ' sesh ' --prompt '⚡  ' \
              --header '  ^a all ^t tmux ^g configs ^x zoxide ^d tmux kill ^f find' \
              --bind 'tab:down,btab:up' \
              --bind 'ctrl-a:change-prompt(⚡  )+reload(sesh list)' \
              --bind 'ctrl-t:change-prompt(🪟  )+reload(sesh list -t)' \
              --bind 'ctrl-g:change-prompt(⚙️  )+reload(sesh list -c)' \
              --bind 'ctrl-x:change-prompt(📁  )+reload(sesh list -z)' \
              --bind 'ctrl-f:change-prompt(🔎  )+reload(fd -H -d 2 -t d -E .Trash . ~)' \
              --bind 'ctrl-d:execute(tmux kill-session -t {})+change-prompt(⚡  )+reload(sesh list)'
      )\""
    '';
  };

  home.packages = with pkgs; [ sesh sqlite ];
}
