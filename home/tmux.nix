{ config, pkgs, lib, ... }:
# tmux ported from ~/dotfiles/tmux/.tmux.conf into native HM.
# Status-bar colors come from Stylix (targets.tmux). Plugins not in nixpkgs
# (ukiyo theme, tmux-line-numbers, agent-indicator) are dropped; ukiyo is
# replaced by the Stylix theme. (Kept Stylix-independent so this module works in
# the headless `base` home profile too — the two pane-border colours below are
# hardcoded kanagawa values rather than pulled from the Stylix palette.)
let
  # tmux sees the Atuin proxy, whose working directory doesn't follow the shell.
  atuinPaneState = pkgs.writeShellScript "tmux-atuin-pane-state" ''
    shell_pid=$(${pkgs.procps}/bin/pgrep -P "$1" -x zsh) || exit 1
    directory=$(${pkgs.coreutils}/bin/readlink "/proc/$shell_pid/cwd") || exit 1
    [[ -d "$directory" && "$directory" != *[$'\t\n']* ]] || exit 1
    printf ':%s\t:' "$directory"

    # Record standalone foreground jobs. Don't replay background jobs or part
    # of a pipeline, which can't be reconstructed from process arguments.
    foreground_pid=$(
      ${pkgs.procps}/bin/ps --ppid "$shell_pid" -o pid=,pgid=,tpgid= |
        ${pkgs.gawk}/bin/awk '$2 == $3 && $3 > 0 { pid = $1; count++ } END { if (count == 1) print pid }'
    )
    if [[ -n "$foreground_pid" ]] &&
      mapfile -d "" -t argv < "/proc/$foreground_pid/cmdline" &&
      [[ -n "''${argv[0]}" ]]; then
      # Use the command name so Resurrect can match it against the allowlist
      # and relaunch via PATH, including when a Nix wrapper used a store path.
      printf '%q' "''${argv[0]##*/}"
      if (( ''${#argv[@]} > 1 )); then
        printf ' %q' "''${argv[@]:1}"
      fi
    fi
    printf '\n'
  '';

  navigatorHasApp = pkgs.writeShellScript "tmux-navigator-has-app" ''
    pane_pid=$1
    pane_tty=$2
    uses_atuin=$3
    pattern=$4

    # Atuin runs the shell and its jobs on an inner PTY.
    if [[ "$uses_atuin" == 1 ]]; then
      read -r pane_tty < <(
        ${pkgs.procps}/bin/ps --ppid "$pane_pid" -o tty= |
          ${pkgs.gawk}/bin/awk -v outer="''${pane_tty#/dev/}" 'NF && $1 != "?" && $1 != outer { print $1; exit }'
      ) || exit 1
    fi

    ${pkgs.procps}/bin/ps -t "$pane_tty" -o pgid=,tpgid=,state=,comm= |
      ${pkgs.gawk}/bin/awk '$1 == $2 && $2 > 0 && $3 !~ /^[TXZ]/ { print $4 }' |
      ${pkgs.gnugrep}/bin/grep -iqEx "$pattern"
  '';

  resurrectWithAtuin = pkgs.tmuxPlugins.resurrect.overrideAttrs (old: {
    postPatch = (old.postPatch or "") + ''
      captureCommand=$(cat <<'EOF'
      if [[ "$pane_command" == "atuin" ]] &&
        IFS=$d read -r atuin_dir atuin_command < <(${atuinPaneState} "$pane_pid"); then
        dir="$atuin_dir"
        full_command="''${atuin_command#:}"
        pane_command="''${full_command%% *}"
        pane_command="''${pane_command:-atuin}"
      else
        full_command="$(pane_full_command "$pane_pid")"
      fi
      EOF
      )
      substituteInPlace scripts/save.sh \
        --replace-fail 'local full_command' 'local full_command atuin_dir atuin_command' \
        --replace-fail 'full_command="$(pane_full_command $pane_pid)"' "$captureCommand" \
        --replace-fail 'echo $dir |' 'printf "%s\n" "$dir" |'
      substituteInPlace scripts/restore.sh \
        --replace-fail 'restore_pane_process "$pane_full_command" "$session_name" "$window_number" "$pane_index" "$dir"' \
          'IFS= read dir <<< "$dir"
          restore_pane_process "$pane_full_command" "$session_name" "$window_number" "$pane_index" "$dir"'
    '';
  });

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
      {
        plugin = vim-tmux-navigator;
        extraConfig = ''
          set -g @vim_navigator_pattern '(\S+/)?g?\.?(view|l?n?vim?x?|fzf|sqlmux)(diff)?(-wrapped)?'
          set -g @vim_navigator_check "${navigatorHasApp} '#{pane_pid}' '#{pane_tty}' '#{==:#{pane_current_command},atuin}' '@vim_navigator_pattern'"
        '';
      }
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
        plugin = resurrectWithAtuin;
        extraConfig = ''
          set -g @resurrect-processes '"~^pi([[:space:]]|$)" "~^opencode([[:space:]]|$)"'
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
