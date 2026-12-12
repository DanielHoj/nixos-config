{ config, pkgs, lib, ... }:
# ThinkPad T14 Gen 2i (Intel i7-1185G7, Iris Xe, AX201). CPU/GPU/SSD/backlight
# tuning comes from nixos-hardware.nixosModules.lenovo-thinkpad-t14-intel
# (wired in flake.nix). Partitioning is declarative in ./disko.nix.
{
  imports = [
    ./hardware-configuration.nix
    ./disko.nix
  ];

  networking.hostName = "thinkpad";

  # Keep the generation menu available, but don't wait five seconds every boot.
  boot.loader.timeout = 1;
  # Start Docker on socket access instead of waiting for network-online at boot.
  virtualisation.docker.enableOnBoot = false;
  # Type=idle delays the greeter while unrelated boot jobs run.
  systemd.services.greetd.serviceConfig.Type = lib.mkForce "simple";

  # Bootstrap password — CHANGE with `passwd` immediately after first boot.
  users.users.danielh.initialPassword = "changeme";

  # WiFi/Bluetooth (AX201) + CPU microcode firmware.
  hardware.enableRedistributableFirmware = true;

  # BlueZ 5.86 reports a failed adapter update even with no settings to apply.
  hardware.bluetooth.package = lib.mkIf (pkgs.bluez.version == "5.86") (
    pkgs.bluez.overrideAttrs (old: {
      patches = old.patches ++ [
        (pkgs.fetchurl {
          url = "https://github.com/bluez/bluez/commit/b9a72fef5cd51f849ce01c9f2775d129a687d855.patch";
          hash = "sha256-WcGEWOlGNAWwOWCAco07cc5fJrSsy3TXqE3ukrQwg8c=";
        })
      ];
    })
  );

  # NixOS lists service files both via profiles and their original store paths.
  services.dbus.brokerPackage = lib.mkIf (pkgs.dbus-broker.version == "37") (
    pkgs.dbus-broker.overrideAttrs (old: {
      patches = old.patches ++ [ ./dbus-broker-service-aliases.patch ];
    })
  );

  # --- Laptop power / thermal ---
  # TLP for battery longevity (charge stops at 80%). Note: TLP and
  # power-profiles-daemon are mutually exclusive — TLP is set-and-forget.
  services.tlp = {
    enable = true;
    settings = {
      CPU_SCALING_GOVERNOR_ON_AC = "performance";
      CPU_SCALING_GOVERNOR_ON_BAT = "powersave";
      CPU_ENERGY_PERF_POLICY_ON_AC = "performance";
      # "power" (max EPP) made the CPU reluctant to ramp up even under load,
      # e.g. browsing felt sluggish stuck around 1.2GHz. balance_performance
      # still saves energy at idle but responds to bursts of load.
      CPU_ENERGY_PERF_POLICY_ON_BAT = "balance_performance";
      # Preserve battery health: keep charge in the 75–80% band.
      START_CHARGE_THRESH_BAT0 = 75;
      STOP_CHARGE_THRESH_BAT0 = 80;
    };
  };
  # ThinkPad DYTC handles thermal policy; thermald refuses this platform.
  services.fwupd.enable = true;      # LVFS firmware updates (ThinkPad)

  # Prefer zram for paging. The systemd initrd reads the ext4 swap file's
  # location and offset from the HibernateLocation EFI variable on resume.
  swapDevices = [
    { device = "/var/lib/swapfile"; size = 32 * 1024; priority = 0; }
  ];
  services.logind.settings.Login = {
    HandleLidSwitch = "sleep";
    SleepOperation = "suspend-then-hibernate suspend";
  };
  systemd.sleep.settings.Sleep = {
    HibernateDelaySec = "2h";
    HibernateOnACPower = false;
  };

  # --- Fingerprint reader (login / sudo / swaylock) ---
  # Enroll once after first boot: `fprintd-enroll` then `fprintd-verify`.
  services.fprintd.enable = true;

  # First install target; do not change casually.
  system.stateVersion = "25.05";
}
