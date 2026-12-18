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

        widgets = {
          left = [
            {
              id = "Launcher";
            }
            {
              id = "Clock";
              formatHorizontal = "h:mm AP ddd, MMM dd";
            }
            {
              id = "ActiveWindow";
            }
            {
              id = "MediaMini";
            }
          ];
          center = [
            {
              id = "Workspace";
              hideUnoccupied = false;
              labelMode = "none";
            }
          ];
          right = [
            {
              id = "Tray";
            }
            {
              id = "NotificationHistory";
            }
            {
              id = "Battery";
              alwaysShowPercentage = true;
              warningThreshold = 30;
            }
            {
              id = "Volume";
            }
            {
              id = "Brightness";
            }
            {
              id = "Network";
            }
            {
              id = "Bluetooth";
            }
            {
              id = "ControlCenter";
            }
          ];
        };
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
        suspendTimeout = 1800; # 30 minutes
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

  # Keep settings.json writable so changes made in Noctalia's settings UI
  # persist. Instead of symlinking a read-only file, deep-merge the Nix
  # settings above onto the live file on every activation (incl. boot):
  # keys set in Nix win; everything else (color scheme, etc.) is left as
  # the UI saved it. Arrays (e.g. bar widgets) are replaced wholesale.
  xdg.configFile."noctalia/settings.json".enable = lib.mkForce false;
  home.activation.noctaliaMutableSettings = lib.hm.dag.entryAfter ["linkGeneration"] (let
    nixSettings = (pkgs.formats.json {}).generate "noctalia-settings.json" config.programs.noctalia-shell.settings;
    jq = "${pkgs.jq}/bin/jq";
  in ''
    f="${config.xdg.configHome}/noctalia/settings.json"
    run mkdir -p "$(dirname "$f")"
    # Replace a leftover read-only symlink from the old setup.
    if [ -L "$f" ]; then run rm "$f"; fi
    if [ -s "$f" ] && ${jq} -e . "$f" >/dev/null 2>&1; then
      tmp="$(mktemp)"
      ${jq} -s '.[0] * .[1]' "$f" ${nixSettings} > "$tmp"
      run install -m644 "$tmp" "$f"
      rm -f "$tmp"
    else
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
