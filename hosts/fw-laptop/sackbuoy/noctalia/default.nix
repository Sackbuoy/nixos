# Noctalia Shell configuration
# A sleek and minimal desktop shell for Wayland (works with Hyprland and Niri)
{
  config,
  lib,
  pkgs,
  inputs,
  ...
}: {
  imports = [
    inputs.noctalia.homeModules.default
  ];

  programs.noctalia-shell = {
    enable = true;

    # The lock screen always shows a generic "Enter your password..." and
    # ignores the PAM prompt text. Show a fingerprint hint only when the prompt
    # comes from pam-fprint-grosshack ("Enter Password or Place finger on
    # fingerprint reader:"), i.e. when the reader is actually listening. When
    # it isn't (e.g. fprintd aborted the scan during a suspend), the prompt
    # falls through to pam_unix's "Password:" and the generic text is shown.
    package = inputs.noctalia.packages.${pkgs.stdenv.hostPlatform.system}.default.overrideAttrs (old: {
      postPatch =
        (old.postPatch or "")
        + ''
          substituteInPlace Modules/LockScreen/LockContext.qml \
            --replace-fail 'infoMessage = I18n.tr("lock-screen.password");' \
                           'infoMessage = /finger/i.test(message) ? "Enter your password or touch the fingerprint sensor" : I18n.tr("lock-screen.password");'
        '';
    });

    # Initial settings only, used when ~/.config/noctalia/settings.json is
    # missing; after that Noctalia's settings UI owns the file (see the
    # noctaliaSeedSettings activation below).
    settings = {
      # Bar configuration - top position like current waybar
      bar = {
        position = "top";
        density = "default";
        showCapsule = true;
        capsuleOpacity = 1;
        backgroundOpacity = 0.93;
        marginVertical = 4;
        marginHorizontal = 4;
        frameRadius = 12;
        outerCorners = true;

      };

      dock = {
        enabled = false;
      };

      # General settings
      general = {
        radiusRatio = 1;
        animationSpeed = 1;
        enableShadows = true;
        enableBlurBehind = true;
        lockOnSuspend = true;
        showSessionButtonsOnLockScreen = true;
        # Start PAM as soon as the lock screen appears so the fingerprint
        # reader is live immediately (password still works in parallel via
        # pam-fprint-grosshack). Leave allowPasswordWithFprintd off: it grabs
        # the sensor itself and would fight grosshack for it.
        autoStartAuth = true;
      };

      # UI settings
      ui = {
        tooltipsEnabled = true;
        panelBackgroundOpacity = 0.93;
        panelsAttachedToBar = true;
      };

      # Wallpaper - let Noctalia manage it
      wallpaper = {
        enabled = true;
        overviewEnabled = true;
        fillMode = "crop";
      };

      # App launcher settings
      appLauncher = {
        position = "center";
        sortByMostUsed = true;
        viewMode = "list";
        showCategories = true;
        enableSettingsSearch = true;
        enableWindowsSearch = true;
        enableSessionSearch = true;
        enableClipboardHistory = true;
      };

      # Control center shortcuts
      controlCenter = {
        position = "close_to_bar_button";
        shortcuts = {
          left = [
            {id = "Network";}
            {id = "Bluetooth";}
            {id = "WallpaperSelector";}
            {id = "NoctaliaPerformance";}
          ];
          right = [
            {id = "Notifications";}
            {id = "PowerProfile";}
            {id = "KeepAwake";}
            {id = "NightLight";}
          ];
        };
      };

      # Night light (replaces hyprsunset)
      nightLight = {
        enabled = false; # User can enable via UI
        autoSchedule = true;
        nightTemp = "4000";
        dayTemp = "6500";
      };

      # Idle management (replaces hypridle)
      idle = {
        enabled = true;
        screenOffTimeout = 600; # 10 minutes
        lockTimeout = 660; # 11 minutes
        suspendTimeout = 3600; # 1 hour (fingerprint unlock stops working after a suspend)
        fadeDuration = 5;
      };

      # Notifications
      notifications = {
        enabled = true;
        location = "top_right";
        normalUrgencyDuration = 8;
        criticalUrgencyDuration = 15;
      };

      # OSD for volume/brightness
      osd = {
        enabled = true;
        location = "top_right";
        autoHideMs = 2000;
      };

      # Audio settings
      audio = {
        volumeStep = 5;
        volumeOverdrive = false;
      };

      # Brightness settings
      brightness = {
        brightnessStep = 5;
        enforceMinimum = true;
      };
    };
  };

  # Noctalia owns settings.json: edits made in its settings UI are never
  # overwritten. The Nix `settings` above are only a seed, written when the
  # file doesn't exist yet (fresh install, or after deleting it to reset).
  # Changing them here does NOT affect an existing settings.json.
  xdg.configFile."noctalia/settings.json".enable = lib.mkForce false;
  home.activation.noctaliaSeedSettings = lib.hm.dag.entryAfter ["linkGeneration"] (let
    nixSettings = (pkgs.formats.json {}).generate "noctalia-settings.json" config.programs.noctalia-shell.settings;
  in ''
    f="${config.xdg.configHome}/noctalia/settings.json"
    # Replace a leftover read-only symlink from the old home-manager setup.
    if [ -L "$f" ]; then run rm "$f"; fi
    if [ ! -e "$f" ]; then
      run mkdir -p "$(dirname "$f")"
      run install -m644 ${nixSettings} "$f"
    fi
  '');

  # Sync the Noctalia avatar (~/.face) into AccountsService so noctalia-greeter
  # can show it. The greeter can't read ~/.face directly (home is 0700);
  # SetIconFile makes accounts-daemon copy it into /var/lib/AccountsService/icons.
  systemd.user.services.sync-avatar = {
    Unit.Description = "Sync ~/.face to AccountsService user icon";
    Service = {
      Type = "oneshot";
      ExecStart = "${pkgs.writeShellScript "sync-avatar" ''
        [ -f "$HOME/.face" ] || exit 0
        exec ${pkgs.systemd}/bin/busctl call --system org.freedesktop.Accounts \
          "/org/freedesktop/Accounts/User$(${pkgs.coreutils}/bin/id -u)" \
          org.freedesktop.Accounts.User SetIconFile s "$HOME/.face"
      ''}";
    };
    Install.WantedBy = ["default.target"];
  };

  systemd.user.paths.sync-avatar = {
    Unit.Description = "Watch ~/.face for avatar changes";
    Path.PathChanged = "%h/.face";
    Install.WantedBy = ["default.target"];
  };
}
