# Umbriel compositor (home-manager side): writes ~/.config/umbriel/config.toml
# Reference: https://docs.noctalia.dev/umbriel/
# Check the generated file with: umbriel config validate
{
  inputs,
  pkgs,
  ...
}: let
  noctalia = args: "spawn noctalia-shell ipc call ${args}";

  # Focus the neighbouring window; at the workspace edge, switch workspace
  # instead. `umbriel msg` exits non-zero when no window lies that way.
  focusOrWorkspace = dir: let
    ws =
      if dir == "left"
      then "previous"
      else "next";
  in
    "spawn ${pkgs.writeShellScript "umbriel-focus-${dir}-or-workspace" ''
      umbriel msg window-focus-${dir} 2>/dev/null || umbriel msg workspace-${ws}
    ''}";
in {
  imports = [inputs.umbriel.homeModules.default];

  programs.umbriel = {
    enable = true;

    settings = {
      general = {
        mod_key = "Super";
        # Noctalia shell (bar, launcher, notifications, lock, wallpaper, idle).
        # Autostart only runs once at login, not on config reload.
        autostart = ["noctalia-shell"];
        # Let Noctalia notifications/activation focus windows (niri's
        # honor-xdg-activation-with-invalid-serial equivalent)
        focus_on_activate = true;
      };

      # Lock on lid close. Events run shell commands, not actions.
      events.lid_close = "noctalia-shell ipc call lockScreen lock";

      # ── Input ──────────────────────────────────────────────────
      input = {
        keyboard = {
          layout = "us";
          numlock_toggle = true;
        };
        touchpad = {
          tap = false;
          natural_scroll = true;
          scroll_factor = 0.2;
          click_method = "clickfinger";
          # left/right follow the horizontal workspace_axis set on each output
          gestures.three_finger = {
            left = "workspaces";
            right = "workspaces";
            up = "overview";
            down = "overview";
          };
        };
        mouse.sensitivity = -0.3;
        focus.follows_mouse = "sloppy";
      };

      # ── Outputs ────────────────────────────────────────────────
      # Left to right: Left external | Right external | Framework laptop
      # Check names with: umbriel outputs
      # workspace_axis = "horizontal": workspaces sit side by side, so the
      # three-finger left/right "workspaces" swipe switches between them.
      output = {
        "Dell Inc. DELL P2419HC 6C9ZJ73" = {
          mode = "1920x1080@60";
          position = [(-3840) 0];
          workspace_axis = "horizontal";
        };
        "Dell Inc. DELL P2425H BJX1B64" = {
          mode = "1920x1080@60";
          position = [(-1920) 0];
          workspace_axis = "horizontal";
        };
        "eDP-1" = {
          mode = "2880x1920@120";
          scale = 2.0;
          position = [0 0];
          workspace_axis = "horizontal";
          focus_at_startup = true;
        };
      };

      # ── Layout ─────────────────────────────────────────────────
      layout = {
        mode = "dwindle";
        gap = 2;
        extent_presets = [0.333 0.5 0.667];
        scrolling.default_extent_fraction = 0.5;
      };

      # ── Appearance ─────────────────────────────────────────────
      appearance = {
        prefer_no_csd = true;
        border_width = 1;
        corner_radius = 12;
        blur = {
          enabled = true;
          optimized = true;
          passes = 2;
          radius = 3;
          noise = 0.02;
          brightness = 0.9;
          contrast = 0.9;
          saturation = 1.1;
        };
      };

      # ── Window rules ───────────────────────────────────────────
      window_rule = [
        {
          match.app_id = "^dev.noctalia.Noctalia$";
          default_floating = true;
          default_floating_size_px = {
            width = 1020;
            height = 900;
          };
        }
        {
          match.app_id = "^dev.noctalia.UmbrielSharePicker$";
          default_floating = true;
          default_floating_size_px = {
            width = 800;
            height = 600;
          };
        }
        {
          match.app_id = "^dev.noctalia.UmbrielShortcuts$";
          default_floating = true;
          default_floating_size_px = {
            width = 940;
            height = 640;
          };
        }
        {
          match.app_id = "^noctalia.*$";
          default_floating = true;
        }
        {
          match.app_id = "^toolbarApp$";
          default_floating = true;
        }
        {
          match.title = "^(Picture-in-Picture|Picture in picture)$";
          default_floating = true;
          default_maximize = false;
          default_position = {
            x = 20;
            y = 20;
            anchor = "bottom_right";
          };
        }
      ];

      # ── Keybinds (starter set) ─────────────────────────────────
      # Defining this table replaces Umbriel's built-in binds entirely.
      # Minimal "can drive the session" set; full port from niri comes next.
      keybinds = {
        "Mod+Return" = {
          action = "spawn foot";
          repeat = false;
        };
        "Mod+Space" = noctalia "launcher toggle";
        "Mod+C" = {
          action = "window-close";
          repeat = false;
        };
        "Mod+O" = {
          action = "overview-toggle";
          repeat = false;
        };
        "Mod+Shift+Q" = "session-quit";
        "Mod+Shift+Slash" = "cheatsheet-toggle";
        "Ctrl+Alt+L" = noctalia "lockScreen lock";

        "Mod+F" = {
          action = "window-toggle-fullscreen";
          repeat = false;
        };

        "Mod+H" = focusOrWorkspace "left";
        "Mod+J" = "window-focus-down";
        "Mod+K" = "window-focus-up";
        "Mod+L" = focusOrWorkspace "right";

        "XF86AudioMute" = {
          action = noctalia "volume muteOutput";
          allow_when_locked = true;
          repeat = false;
        };
        "XF86AudioRaiseVolume" = {
          action = noctalia "volume increase";
          allow_when_locked = true;
        };
        "XF86AudioLowerVolume" = {
          action = noctalia "volume decrease";
          allow_when_locked = true;
        };
        "XF86MonBrightnessUp" = {
          action = noctalia "brightness increase";
          allow_when_locked = true;
        };
        "XF86MonBrightnessDown" = {
          action = noctalia "brightness decrease";
          allow_when_locked = true;
        };
        "XF86AudioPlay" = {
          action = noctalia "media playPause";
          allow_when_locked = true;
          repeat = false;
        };
        "XF86AudioNext" = {
          action = noctalia "media next";
          allow_when_locked = true;
        };
        "XF86AudioPrev" = {
          action = noctalia "media previous";
          allow_when_locked = true;
        };
      };
    };
  };
}
