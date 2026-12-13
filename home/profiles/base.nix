{ pkgs, ... }:
# Small SSH-friendly environment on every host.
{
  home.username = "danielh";
  home.homeDirectory = "/home/danielh";
  home.stateVersion = "26.05";

  home.sessionVariables = { EDITOR = "nvim"; VISUAL = "nvim"; };
  programs.zsh.enable = true;
  programs.tmux.enable = true;
  programs.eza.enable = true;
  programs.zoxide.enable = true;
  programs.fzf.enable = true;
  programs.starship = {
    enable = true;
    settings = builtins.fromTOML (builtins.readFile ../starship.toml);
  };
  programs.git = {
    enable = true;
    settings.user.name = "DanielH";
    settings.user.email = "danielhoj1990@gmail.com";
    settings.init.defaultBranch = "main";
  };

  home.packages = with pkgs; [
    btop yazi ripgrep fd curl wget rsync unzip jq openssl
    smartmontools usbutils
  ];
}
