{ lib, pkgs, niri-flake, ... }:
let
  niriPackages = niri-flake.packages.${pkgs.stdenv.hostPlatform.system};
in
{
  programs.niri.enable = true;
  programs.niri.package = niriPackages.niri-unstable;
  niri-flake.cache.enable = true;
  programs.regreet.enable = true;
  # greetd starts sessions with a fresh PAM environment. Scope this to the
  # greeter binary so GTK skips portal discovery only on the login screen.
  programs.regreet.package = pkgs.runCommand "regreet-no-portals" {
    inherit (pkgs.regreet) meta version;
    nativeBuildInputs = [ pkgs.makeWrapper ];
  } ''
    makeWrapper ${lib.getExe pkgs.regreet} "$out/bin/regreet" --set GDK_DEBUG no-portals
  '';

  hardware.bluetooth.enable = true;
  services.blueman.enable = true;
  services.udisks2.enable = true;
  services.gvfs.enable = true;
  boot.supportedFilesystems = [ "ntfs" "exfat" ];
  users.users.danielh.extraGroups = [ "video" ];

  # --- Wayland session prerequisites ---
  security.polkit.enable = true;
  # OpenCode's Linux binary loads the Wayland clipboard library at runtime.
  programs.nix-ld.libraries = [ pkgs.wayland ];
  # swaylock needs a PAM service to verify the password (else it hangs on "validating").
  security.pam.services.swaylock = { };
  # Secret Service (keyring) so apps like Proton Pass can store their session key.
  services.gnome.gnome-keyring.enable = true;
  services.dbus.enable = true;
  # swayosd ships a udev rule granting the `video` group write access to the
  # backlight brightness node. home-manager's services.swayosd only runs the
  # daemon, it doesn't install this, so brightness keys silently no-op
  # without it (volume works fine since PipeWire needs no special perms).
  services.udev.packages = [ pkgs.swayosd ];
  # Portals: gtk for the file chooser/settings, gnome for screencast (so
  # screen-sharing in Zoom/Meet/browsers works), gnome-keyring for the Secret
  # portal. Interface names are case-sensitive.
  xdg.portal = {
    enable = true;
    extraPortals = [ pkgs.xdg-desktop-portal-gtk pkgs.xdg-desktop-portal-gnome ];
    config.common = {
      default = [ "gtk" ];
      "org.freedesktop.impl.portal.ScreenCast" = [ "gnome" ];
      "org.freedesktop.impl.portal.Screenshot" = [ "gnome" ];
      "org.freedesktop.impl.portal.Secret" = [ "gnome-keyring" ];
    };
  };

  # --- Audio (PipeWire) ---
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    pulse.enable = true;
  };
  # Retain speech synthesis without pulling in the optional MBROLA voice bank.
  services.speechd.package = pkgs.speechd.override {
    espeak = pkgs.espeak.override { mbrolaSupport = false; };
  };

  # Stylix supplies the main fonts; NixOS provides fallback and metric-compatible fonts.
  fonts.packages = with pkgs; [
    nerd-fonts.fira-code
    inter
  ];

  # X11 app support: niri (25.08+) natively spawns xwayland-satellite and
  # exports $DISPLAY on demand — it just needs the binary on PATH.
  environment.systemPackages = [ niriPackages.xwayland-satellite-unstable ];

  # --- Wayland-friendly env ---
  environment.sessionVariables.NIXOS_OZONE_WL = "1";
}
