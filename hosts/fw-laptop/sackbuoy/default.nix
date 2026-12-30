# Home Manager configuration for sackbuoy on fw-laptop
{
  pkgs,
  config,
  ...
}: {
  imports = [
    # Host-specific desktop configurations
    # ./hypr
    ./niri # still provides grim/cliphist/wf-recorder + polkit agent
    ./umbriel
    ./noctalia # Noctalia shell (replaces waybar, fuzzel, wayle, etc.)
    # ./wofi # Replaced by Noctalia launcher
    # ./fuzzel # Replaced by Noctalia launcher
    # ./waybar # Replaced by Noctalia bar
  ];

  # User info
  home.username = "sackbuoy";
  home.stateVersion = "24.11";

  # Enable all shared modules
  myHome = {
    # Shell configuration
    shell = {
      enable = true;
      zsh = {
        enableTmuxAutostart = true;
        enableKrew = true;
        enableKubectlCompletion = true;
        extraInitContent = ''
          export NIX_PATH=nixpkgs=https://github.com/NixOS/nixpkgs/archive/nixos-unstable.tar.gz:$NIX_PATH
        '';
      };
    };

    # Git with commit signing
    git = {
      enable = true;
      userName = "Sackbuoy";
      userEmail = "cameronkientz@proton.me";
      signing = {
        enable = true;
        key = "~/.ssh/id_ed25519.pub";
        format = "ssh";
      };
    };

    # Terminals
    terminal.alacritty.enable = false;
    terminal.ghostty.enable = false;
    terminal.foot.enable = true;

    # Herdr agent harness
    herdr.enable = true;

    # Tmux with vim integration
    tmux = {
      enable = true;
      enableVimNavigator = true;
      rightPlugins = "kube";
      leftPlugins = "gcloud git";
    };

    # Directory navigation
    zoxide.enable = true;

    # Kubectl helper scripts
    scripts.kubectl.enable = true;
  };

  # Additional packages
  home.packages = with pkgs; [
    bat
    eza
  ];

  # Cursor theme
  home.pointerCursor = {
    enable = true;
    name = "Adwaita";
    package = pkgs.adwaita-icon-theme;
    size = 24;
    gtk.enable = true;
    x11.enable = true;
  };

  # Host-specific files
  home.file = {
    # Screen recording script (Linux-specific)
    "${config.home.homeDirectory}/.bin/screenrecord" = {
      text = ''
        #!/usr/bin/env bash
        output=$(pgrep wf-recorder)
        if [[ -z "$output" ]]; then
          wf-recorder -g "$(slurp)" -f ${config.home.homeDirectory}/Videos/ScreenRecordings/$(date +%Y-%m-%d_%H-%m-%s).mp4
        else
          pkill wf-recorder
          notify-send "Recording Saved"
        fi
      '';
      executable = true;
    };
  };

  # Delete anything in ~/.cache not used for 30 days (systemd-tmpfiles-clean,
  # daily). Apps rebuild what they need. Skipped: caches that break when
  # files vanish from inside them (nix's git-backed fetch cache, uv's index).
  systemd.user.tmpfiles.rules = [
    "e %C - - - 30d"
    "x %C/nix"
    "x %C/uv"
  ];

  # Session variables
  home.sessionVariables = {
    VISUAL = "nvim";
    EDITOR = "nvim";
    NIXOS_OZONE_WL = "1";
    NIXPKGS_ALLOW_UNFREE = "0";
    # Proton Pass CLI: keep its local key in gnome-keyring (Secret Service)
    # instead of the kernel keyring. The greetd login creates no session
    # keyring (no pam_keyinit), and the fallback user-session keyring can't
    # read possessor-only keys, so the default fails with AccessDenied.
    PROTON_PASS_LINUX_KEYRING = "dbus";
  };

  # Firefox
  programs.firefox.enable = true;
  programs.firefox.configPath = "${config.xdg.configHome}/mozilla/firefox";
}
