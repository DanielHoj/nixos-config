{ pkgs, ... }:
# Shared palette for terminal, desktop apps, waybar and niri.
{
  stylix = {
    enable = true;
    polarity = "dark";
    base16Scheme = "${pkgs.base16-schemes}/share/themes/kanagawa.yaml";
    image = ../home/wallpapers/kanagawa-bw.jpg;

    cursor = {
      name = "Adwaita";
      package = pkgs.adwaita-icon-theme;
      size = 24;
    };

    fonts = {
      monospace = {
        name = "JetBrainsMono Nerd Font";
        package = pkgs.nerd-fonts.jetbrains-mono;
      };
      sansSerif = {
        name = "Cantarell";
        package = pkgs.cantarell-fonts;
      };
      serif = {
        name = "Noto Serif";
        package = pkgs.noto-fonts;
      };
      emoji = {
        name = "Noto Color Emoji";
        package = pkgs.noto-fonts-color-emoji;   # renamed from noto-fonts-emoji in nixpkgs 26.05
      };
      sizes = {
        terminal = 11;
        applications = 11;
      };
    };

    opacity.terminal = 0.97;
  };
}
