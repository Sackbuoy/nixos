# Umbriel compositor (home-manager side): writes ~/.config/umbriel/config.toml
# Reference: https://docs.noctalia.dev/umbriel/
# Check the generated file with: umbriel config validate
{
  inputs,
  pkgs,
  lib,
  ...
}: let
  noctalia = args: "spawn noctalia-shell ipc call ${args}";

  # screengrab <shot|record> <file|clip>
  # Drag a region, or click a window to grab all of it (Esc cancels).
  # Recording toggles: running the
  # record mode again (either variant) stops the current recording.
  #   shot file   -> ~/Pictures/Screenshots/*.png
  #   shot clip   -> PNG image on the clipboard
  #   record file -> ~/Videos/ScreenRecordings/*.mp4
  #   record clip -> mp4 in ~/.cache/screengrab, file URI on the clipboard
  #                  (paste into chat apps / file managers)
  screengrab = pkgs.writeShellApplication {
    name = "screengrab";
    runtimeInputs = with pkgs; [
      grim
      slurp
      wl-clipboard
      (wf-recorder.override {ffmpeg = ffmpeg_8;})
      jq
      libnotify
      procps
    ];
    text = ''
      kind=''${1:?usage: screengrab <shot|record> <file|clip>}
      dest=''${2:?usage: screengrab <shot|record> <file|clip>}
      stamp=$(date +%Y-%m-%d_%H-%M-%S)

      # Stop an in-progress recording; the recording process finishes up.
      if [[ $kind == record ]] && pgrep -x wf-recorder >/dev/null; then
        pkill -INT -x wf-recorder
        exit 0
      fi

      # Boxes of every visible window in global layout coords: slurp reads
      # them from stdin so a plain click snaps to a window, a drag is free.
      # Window x/y may be output-local; add the output offset when they fall
      # outside that output's global rect.
      boxes=$(jq -rn \
        --argjson wins "$(umbriel windows --json)" \
        --argjson outs "$(umbriel outputs --json)" '
        $wins[]
        | select(.visible and (.minimized | not))
        | . as $w
        | ($outs[] | select(.name == $w.output)) as $o
        | ($o.position.x) as $ox | ($o.position.y) as $oy
        | (if $w.x >= $ox and $w.x < $ox + $o.logical_size.width
           then $w.x else $w.x + $ox end) as $x
        | (if $w.y >= $oy and $w.y < $oy + $o.logical_size.height
           then $w.y else $w.y + $oy end) as $y
        | "\($x),\($y) \($w.w)x\($w.h) \($w.app_id)"')

      geom=$(slurp -d <<<"$boxes") || exit 0

      case "$kind:$dest" in
        shot:file)
          dir=$HOME/Pictures/Screenshots
          mkdir -p "$dir"
          grim -g "$geom" "$dir/$stamp.png"
          notify-send -i "$dir/$stamp.png" "Screenshot saved" "$dir/$stamp.png"
          ;;
        shot:clip)
          grim -g "$geom" - | wl-copy --type image/png
          notify-send "Screenshot copied to clipboard"
          ;;
        record:*)
          if [[ $dest == clip ]]; then
            dir=''${XDG_CACHE_HOME:-$HOME/.cache}/screengrab
          else
            dir=$HOME/Videos/ScreenRecordings
          fi
          mkdir -p "$dir"
          out="$dir/$stamp.mp4"
          notify-send "Recording started" "Press the record bind again to stop"
          wf-recorder -g "$geom" -f "$out" || true
          if [[ $dest == clip ]]; then
            wl-copy --type text/uri-list "file://$out"
            notify-send "Recording copied to clipboard" "$out"
          else
            notify-send "Recording saved" "$out"
          fi
          ;;
        *)
          echo "usage: screengrab <shot|record> <file|clip>" >&2
          exit 2
          ;;
      esac
    '';
  };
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
          # Workspaces are stacked vertically (workspace_axis on each output),
          # so up/down swipes switch workspaces. Left/right unbound for now.
          gestures.three_finger = {
            up = "workspaces";
            down = "workspaces";
            left = "none";
            right = "none";
          };
        };
        mouse.sensitivity = -0.3;
        focus.follows_mouse = "sloppy";
      };

      # ── Outputs ────────────────────────────────────────────────
      # Left to right: Left external | Right external | Framework laptop
      # Check names with: umbriel outputs
      # workspace_axis = "vertical": workspaces stack top to bottom (niri-style),
      # switched with three-finger up/down swipes and Mod+J/K.
      output = {
        "Dell Inc. DELL P2419HC 6C9ZJ73" = {
          mode = "1920x1080@60";
          position = [(-3840) 0];
          workspace_axis = "vertical";
        };
        "Dell Inc. DELL P2425H BJX1B64" = {
          mode = "1920x1080@60";
          position = [(-1920) 0];
          workspace_axis = "vertical";
        };
        "eDP-1" = {
          # 60Hz for battery life; switch back to @120 for smoothness
          mode = "2880x1920@60";
          scale = 2.0;
          position = [0 0];
          workspace_axis = "vertical";
          focus_at_startup = true;
        };
      };

      # ── Layout ─────────────────────────────────────────────────
      layout = {
        mode = "dwindle";
        gap = 2;
        extent_presets = [0.333 0.5 0.667];
        scrolling.default_extent_fraction = 0.5;
        # Cancel the outer edge padding (gap + border_width = 3px) on the left
        # so the leftmost window's content touches the screen edge: slamming
        # the pointer left then lands on the window (e.g. Zen's auto-hiding
        # sidebar) instead of the compositor-owned gap. Keep in sync with
        # gap/border_width.
        struts.left = -3;
        struts.right = -3;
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
          # Claude Desktop (Electron) keeps sending activation requests, and
          # with general.focus_on_activate = true each one yanks focus back to
          # its workspace. Opt it out; clicking it/its notifications still works.
          match.app_id = "^[Cc]laude$";
          focus_on_activate = false;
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
      keybinds =
        # ── Workspaces 1-9 on the focused output (as in niri) ──────
        # Alt+N focuses workspace N; Alt+Shift+N moves the window there.
        lib.listToAttrs (lib.concatMap (n: let
          i = toString n;
        in [
          (lib.nameValuePair "Alt+${i}" "workspace-switch --index ${i}")
          (lib.nameValuePair "Alt+Shift+${i}" "window-move-to-workspace --index ${i}")
        ]) (lib.range 1 9))
        // {
          "Mod+Return" = {
            action = "spawn foot";
            repeat = false;
          };
          "Mod+Space" = noctalia "launcher toggle";
          # Clipboard history (as in niri)
          "Mod+V" = {
            action = noctalia "launcher clipboard";
            repeat = false;
          };
          "Mod+E" = {
            action = "spawn luciole";
            repeat = false;
          };

          # Capture: drag a region or click a window (Esc cancels). Shift = clipboard.
          "Mod+P" = {
            action = "spawn ${lib.getExe screengrab} shot file";
            repeat = false;
          };
          "Mod+Shift+P" = {
            action = "spawn ${lib.getExe screengrab} shot clip";
            repeat = false;
          };
          "Mod+R" = {
            action = "spawn ${lib.getExe screengrab} record file";
            repeat = false;
          };
          "Mod+Shift+R" = {
            action = "spawn ${lib.getExe screengrab} record clip";
            repeat = false;
          };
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

          # ── Focus (vim-style; J/K cross into the workspace below/above) ──
          "Mod+H" = "window-focus-left";
          "Mod+J" = "window-focus-or-workspace-down";
          "Mod+K" = "window-focus-or-workspace-up";
          "Mod+L" = "window-focus-right";

          # ── Move windows (J/K carry the window into the next workspace) ──
          "Mod+Shift+H" = "window-move-left";
          "Mod+Shift+J" = "window-move-or-workspace-down";
          "Mod+Shift+K" = "window-move-or-workspace-up";
          "Mod+Shift+L" = "window-move-right";

          # ── Monitors: focus / move window ──────────────────────────
          "Ctrl+Shift+H" = "output-focus-left";
          "Ctrl+Shift+L" = "output-focus-right";
          "Ctrl+Shift+Mod+H" = "window-move-to-output-left";
          "Ctrl+Shift+Mod+L" = "window-move-to-output-right";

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
