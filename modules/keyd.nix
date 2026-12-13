{ config, pkgs, ... }:
# System-wide key remapping via keyd.
let
  keyd = config.services.keyd.package;
in
{
  services.keyd = {
    enable = true;
    keyboards.default = {
      ids = [ "*" ];
      settings = {
        main = {
          # Caps Lock: tap = Escape, hold = Super (home-row niri Mod key).
          # overloadt2: resolves as hold after 180ms OR on an intervening key tap,
          # so a quick tap fires Esc promptly and chords (Caps+D) stay reliable.
          capslock = "overloadt2(meta, esc, 180)";
        };
        # Emacs-style navigation while Ctrl is held.
        control = {
          n = "down";
          p = "up";
        };
      };
    };
  };

  # keyd gives this group control of its socket. Start with that primary group
  # so keyd can own the socket without CAP_SETGID in the hardened system unit.
  users.groups.keyd = { };
  users.users.danielh.extraGroups = [ "keyd" ];
  systemd.services.keyd.serviceConfig.Group = "keyd";

  home-manager.users.danielh = {
    xdg.configFile."keyd/app.conf".text = ''
      # The application mapper lowercases app IDs and replaces dots with dashes.
      [com-mitchellh-ghostty]
      control.p = C-p
      control.n = C-n
    '';

    systemd.user.services.keyd-application-mapper = {
      Unit = {
        Description = "Pass Ctrl+P and Ctrl+N through in Ghostty";
        After = [ "niri.service" ];
        PartOf = [ "graphical-session.target" ];
      };
      Service = {
        ExecCondition = "${pkgs.coreutils}/bin/test -w /run/keyd.socket";
        Environment = "KEYD_BIN=${keyd}/bin/keyd";
        ExecStart = "${keyd}/bin/keyd-application-mapper";
        ExecStopPost = "-${keyd}/bin/keyd bind reset";
        Restart = "on-failure";
      };
      Install.WantedBy = [ "graphical-session.target" ];
    };
  };
}
