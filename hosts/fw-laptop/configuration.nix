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
      };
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
    power = {
      enable = true;
      batteryGovernor = "powersave";
      batteryTurbo = "never";
      chargerGovernor = "performance";
      chargerTurbo = "auto";
    };

    # Fingerprint reader (Goodix, Framework 13 AMD)
    # After rebuild: fprintd-enroll sackbuoy
    fingerprint.enable = true;

    # Keyboard remapping
    keyd = {
      enable = true;
      capsLockBehavior = "escape-meta";
      swapEscapeCapsLock = true;
    };

    # Desktop environment
    desktop = {
      enable = true;
      defaultBrowser = "zen.desktop";
      defaultEmailClient = "proton-mail.desktop";
      hyprland.enable = true;
      niri = {
        enable = true;
        setAsDefault = true;
      };
    };
  };

  # ============================================================================
  # Bootloader
  # ============================================================================

  boot.loader.systemd-boot.enable = true;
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

  # ============================================================================
  # Services
  # ============================================================================

  services.tailscale.enable = true;
  services.openssh.enable = true;
  services.printing.enable = false;
  services.flatpak.enable = false;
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
  # Systemd Services
  # ============================================================================

  # Fix network after suspend
  systemd.services.fix-network-after-suspend = {
    description = "Fix network after suspend";
    wantedBy = ["suspend.target"];
    after = ["suspend.target"];
    script = ''
      ${pkgs.systemd}/bin/systemctl restart NetworkManager
    '';
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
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
    wayle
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
