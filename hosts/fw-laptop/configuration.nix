# Framework Laptop NixOS Configuration
{
  pkgs,
  lib,
  inputs,
  ...
}: {
  imports = [
    ./hardware-configuration.nix
    ./networking.nix
    inputs.nixos-hardware.nixosModules.framework-13-7040-amd
    inputs.luciole.nixosModules.default
  ];

  # ============================================================================
  # System Module Configuration (mySystem.*)
  # ============================================================================

  mySystem = {
    # Graphics/GPU
    graphics = {
      enable = true;
      driver = "amdgpu";
      enable32Bit = true;
    };
    # Nix settings
    nix = {
      enableFlakes = true;
      gc = {
        enable = true;
        olderThan = "7d";
        frequency = "daily";
        keep = 3; # always keep the 3 newest of each profile, however old
      };
      flake = "/home/sackbuoy/.config/nixos"; # NH_FLAKE for `nh os switch`
      trustedUsers = ["root" "sackbuoy"];
      allowUnfree = true;
    };

    # Locale
    locale = {
      timezone = "America/Chicago";
      language = "en_US.UTF-8";
    };

    # Audio with Bluetooth
    audio = {
      enable = true;
      bluetooth.enable = true;
      jack.enable = true;
    };

    # Container runtime
    containers = {
      enable = true;
      backend = "docker";
      dockerCompat = true;
    };

    # Power management for laptop
    # power-profiles-daemon; auto-switches power-saver (boost off) on battery
    # and performance on AC. Override per session with `powerprofilesctl set`.
    power = {
      enable = true;
      backend = "power-profiles-daemon";
      ppd = {
        batteryProfile = "power-saver";
        acProfile = "performance";
      };
    };

    # Fingerprint reader (Goodix, Framework 13 AMD)
    # After rebuild: fprintd-enroll sackbuoy
    fingerprint.enable = true;

    # Keyboard remapping
    keyd = {
      enable = true;
      capsLockBehavior = "escape-meta";
      swapEscapeCapsLock = true;
      # Stock Caps Lock/Escape while liz is the active user
      plainUsers = ["liz"];
    };

    # Desktop environment
    desktop = {
      enable = true;
      defaultBrowser = "zen.desktop";
      defaultEmailClient = "proton-mail.desktop";
      defaultFileManager = "dev.noctalia.luciole.desktop";
      hyprland.enable = false; # unused; config kept in modules/system/desktop/hyprland.nix and sackbuoy/hypr
      niri.enable = true; # kept as a fallback session
      cosmic = {
        enable = true; # liz's desktop
        # Chrome is liz's; anyone without it falls through to Zen.
        defaultApplications = lib.genAttrs [
          "text/html"
          "application/xhtml+xml"
          "x-scheme-handler/http"
          "x-scheme-handler/https"
        ] (_: ["google-chrome.desktop" "zen.desktop"]);
      };
      umbriel = {
        enable = true;
        setAsDefault = true;
      };
    };
  };

  # Re-enable panel self-refresh (saves ~0.3-1W on a static screen).
  # nixos-hardware disables it for the 7840U flip_done/DMCUB freeze
  # (drm/amd#4141), fixed by AMD commits backported in 7.1.6 and 7.1.8.
  # If the display freezes, check `journalctl -k -b -1 | grep -i dmcub`
  # and remove this line.
  hardware.amdgpu.dcDebugMask.disablePsr = false;

  # ============================================================================
  # Bootloader
  # ============================================================================

  boot.loader.systemd-boot.enable = true;
  # Only the newest 10 generations get a boot menu entry (keeps /boot from filling)
  boot.loader.systemd-boot.configurationLimit = 10;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.kernelPackages = pkgs.linuxPackages_latest;
  boot.initrd.systemd.enable = true;
  boot.supportedFilesystems = ["nfs"];

  # ============================================================================
  # Display Manager
  # ============================================================================

  # Ly display manager (from existing module)
  # Imported via modules/system/ly.nix

  # ============================================================================
  # Users
  # ============================================================================

  users.defaultUserShell = pkgs.zsh;

  users.users.sackbuoy = {
    isNormalUser = true;
    description = "cameron";
    shell = pkgs.zsh;
    extraGroups = ["networkmanager" "wheel" "docker" "dialout" "incus-admin"];
  };

  # Guest-ish account for Liz: no wheel, so no sudo or system changes.
  # Set the password with `sudo passwd liz`. She picks her desktop (COSMIC,
  # or any other session enabled above) at the login screen.
  users.users.liz = {
    isNormalUser = true;
    description = "Liz";
    shell = pkgs.bashInteractive;
    extraGroups = ["networkmanager"];
  };

  # ============================================================================
  # Programs
  # ============================================================================

  programs.zsh.enable = true;
  programs.fish.enable = true;
  programs.gamemode.enable = true;
  programs.nix-index-database.comma.enable = true;
  programs.steam = {
    enable = true;
    gamescopeSession.enable = true;
  };
  programs.localsend.enable = true;
  # Noctalia's file manager; also provides org.freedesktop.FileManager1
  # ("show in folder") and is the inode/directory default (see desktop above)
  programs.luciole = {
    enable = true;
    package = inputs.luciole.packages.${pkgs.stdenv.hostPlatform.system}.default;
  };

  # ============================================================================
  # Services
  # ============================================================================

  services.tailscale = {
    enable = true;
    # Loosens NixOS's reverse-path filter so replies from the router's
    # subnet route aren't dropped.
    useRoutingFeatures = "client";
    # Applied with `tailscale set` on every boot, so it's declarative.
    extraSetFlags = ["--accept-routes"];
    openFirewall = true; # UDP 41641 for direct peer connections
  };

  # Lets Tailscale handle only its own names (*.ts.net) instead of
  # taking over /etc/resolv.conf.
  services.resolved.enable = true;

  services.openssh.enable = true;
  # Printing: driverless IPP printers on the network are found via mDNS and
  # added automatically (cups-browsed), so no admin step is needed.
  services.printing = {
    enable = true;
    drivers = [pkgs.gutenprint];
  };
  services.avahi = {
    enable = true;
    nssmdns4 = true;
  };
  services.fwupd.enable = true;
  services.rpcbind.enable = true;
  services.bootvine.enable = true;
  services.gvfs.enable = true;

  # Open WebUI for local LLM
  services.open-webui = {
    enable = false;
    package = pkgs.open-webui;
    environment = {
      ANONYMIZED_TELEMETRY = "False";
      DO_NOT_TRACK = "True";
      SCARF_NO_ANALYTICS = "True";
      OLLAMA_API_BASE_URL = "http://10.0.0.55:11434/api";
      OLLAMA_BASE_URL = "http://10.0.0.55:11434";
    };
  };

  # ============================================================================
  # Environment
  # ============================================================================

  # Secret storage for Chromium-based browsers
  environment.sessionVariables.KWALLET_PAM_LOGIN = "1";

  # Steam Proton compatibility tools
  environment.sessionVariables.STEAM_EXTRA_COMPAT_TOOLS_PATHS = "/home/sackbuoy/.steam/root/compatibilitytools.d";

  # ============================================================================
  # Fonts
  # ============================================================================

  fonts.packages = [
    pkgs.maple-mono.NF
    pkgs.nerd-fonts.symbols-only
    # Microsoft document fonts (Times New Roman, Arial, Calibri, ...) so
    # class documents render as intended
    pkgs.corefonts
    pkgs.vista-fonts
  ];

  # ============================================================================
  # System Packages
  # ============================================================================

  environment.systemPackages = with pkgs; [
    vim
    wget
    git
    tmux
    ripgrep
    libgcc
    tailscale
    # wayle # replaced by Noctalia
    libnotify
    glib
    libcap
    lsof
    alejandra
    kdePackages.kwallet
    kdePackages.kwalletmanager
    inputs.zen-browser.packages.${pkgs.stdenv.hostPlatform.system}.default
    mangohud
    protonup-ng
    xwayland-satellite
    parted
  ];

  # ============================================================================
  # State Version
  # ============================================================================

  system.stateVersion = "24.11";
}
