{ pkgs, zen-browser, ... }:
# Zen browser, configured declaratively via zen-browser-flake's Home Manager
# module (the `beta` variant → the `zen-beta` binary that niri's Mod+B spawns).
# The module wraps HM's Firefox module, so extensions/policies, about:config
# prefs, containers and spaces are all managed here.
let
  amo = slug: "https://addons.mozilla.org/firefox/downloads/latest/${slug}/latest.xpi";
  forced = slug: { install_url = amo slug; installation_mode = "force_installed"; };
in
{
  imports = [ zen-browser.homeModules.beta ];

  # Make Zen the default browser so terminal link-clicks / xdg-open use it
  # instead of Chrome (which had registered itself as default). HM manages
  # ~/.config/mimeapps.list; the claude-cli handler is preserved below.
  xdg.mimeApps = {
    enable = true;
    defaultApplications = {
      "text/html" = "zen-beta.desktop";
      "x-scheme-handler/http" = "zen-beta.desktop";
      "x-scheme-handler/https" = "zen-beta.desktop";
      "x-scheme-handler/about" = "zen-beta.desktop";
      "x-scheme-handler/unknown" = "zen-beta.desktop";
      # Claude Code CLI URL handler (was in the pre-HM mimeapps.list).
      "x-scheme-handler/claude-cli" = "claude-code-url-handler.desktop";
    };
  };

  programs.zen-browser = {
    enable = true;

    # Enforced org policies (policies.json) — the user cannot change these.
    policies = {
      DisableTelemetry = true;
      DisablePocket = true;
      DontCheckDefaultBrowser = true;
      ExtensionSettings = {
        "uBlock0@raymondhill.net" = forced "ublock-origin";
        "addon@darkreader.org" = forced "darkreader";
        "78272b6fa58f4a1abaac99321d503a20@proton.me" = forced "proton-pass";
        "vpn@proton.ch" = forced "proton-vpn-firefox-extension";
        # Tridactyl reads its configuration through the native messenger below.
        "tridactyl.vim@cmcaine.co.uk" = forced "tridactyl-vim";
      };
    };

    profiles.default = {
      # Let Tridactyl handle Ctrl+J/K. Zen 1.24+ uses about:keyboard.
      keyboardShortcuts = [
        { id = "key_search"; disabled = true; }
        { id = "key_search2"; disabled = true; }
      ];

      # about:config prefs (prefs.js) — defaults, still changeable in-browser.
      settings = {
        "zen.workspaces.continue-where-left-off" = true;
        "zen.welcome-screen.seen" = true;
      };

      # One isolated cookie jar per space (Firefox contextual identities).
      containersForce = true;   # prune containers not declared here
      containers = {
        Personal = { color = "purple"; icon = "fingerprint"; id = 1; };
        Dev      = { color = "blue";   icon = "briefcase";   id = 2; };
      };

      # Keep the existing workspace identities across the browser upgrade.
      # Close Zen before switching so the module can lock the session file.
      spacesForce = true;       # prune spaces not declared here
      spaces = {
        "Personal" = {
          id = "a1b2c3d4-0001-4e5f-8a9b-0123456789ab";
          position = 1000;
          icon = "🏠";
          container = 1;
        };
        "Dev" = {
          id = "a1b2c3d4-0002-4e5f-8a9b-0123456789ab";
          position = 2000;
          icon = "🧑‍💻";
          container = 2;
        };
      };
    };
  };

  # --- Tridactyl ---
  # Native messenger: unlocks the features that need to escape the extension
  # sandbox — reading tridactylrc from disk, `:editor` ($EDITOR), shell `!`,
  # `:restart`. Zen is Gecko-based and looks for host manifests in
  # ~/.mozilla/native-messaging-hosts/ (verified against libxul), even though
  # its profile lives under ~/.config/zen. The manifest whitelists the stable
  # id tridactyl.vim@cmcaine.co.uk and points at native_main in the store.
  home.file.".mozilla/native-messaging-hosts/tridactyl.json".source =
    "${pkgs.tridactyl-native}/lib/mozilla/native-messaging-hosts/tridactyl.json";

  # Declarative config — auto-sourced on startup once the native messenger is
  # present. This is the whole point of choosing Tridactyl over Vimium.
  xdg.configFile."tridactyl/tridactylrc".text = ''
    " Managed by nixos-config (home/zen.nix). Edit here, not in-browser.

    " Vim-style tab switching (the original goal): C-j = next, C-k = prev.
    bind <C-j> tabnext
    bind <C-k> tabprev
  '';

}
