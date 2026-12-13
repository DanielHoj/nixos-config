{ pkgs, ... }:
{
  imports = [ ./tailscale.nix ];

  # --- Boot (UEFI, systemd-boot) ---
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  # Cap kept generations so the 1 GiB ESP can't fill with old kernels.
  boot.loader.systemd-boot.configurationLimit = 10;

  # --- Nix / flakes ---
  nix.settings.experimental-features = [ "nix-command" "flakes" ];
  nixpkgs.config.allowUnfree = true;
  # Disk hygiene: dedup the store + prune old generations weekly.
  nix.settings.auto-optimise-store = true;
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 30d";
  };

  # --- Networking ---
  networking.networkmanager.enable = true;

  # --- Locale / time ---
  time.timeZone = "Europe/Copenhagen";
  i18n.defaultLocale = "en_DK.UTF-8";
  console.keyMap = "us";

  zramSwap.enable = true;

  # --- User ---
  users.users.danielh = {
    isNormalUser = true;
    description = "danielh";
    extraGroups = [ "wheel" "networkmanager" ];
    shell = pkgs.zsh;
    # Host SSH key so a workstation can drive this box over SSH.
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAINgxQ+TL2YRSEjor/6mXuOv6Sq57ncBjZQBjD+JXYm8t danielhoj1990@gmail.com"
    ];
  };
  programs.zsh.enable = true;

  # Passwords are set locally with passwd. OpenSSH accepts keys only.
  services.openssh.enable = true;
  services.openssh.settings.PasswordAuthentication = false;
  services.openssh.settings.KbdInteractiveAuthentication = false;

  environment.systemPackages = with pkgs; [ git neovim ];
}
