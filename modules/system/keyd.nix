# Keyboard remapping configuration module (keyd)
{
  config,
  lib,
  pkgs,
  ...
}:
with lib; let
  cfg = config.mySystem.keyd;
in {
  options.mySystem.keyd = {
    enable = mkEnableOption "keyd keyboard remapping";

    capsLockBehavior = mkOption {
      type = types.enum ["escape" "meta" "escape-meta" "ctrl" "none"];
      default = "escape-meta";
      description = ''
        How CapsLock should behave:
        - escape: CapsLock acts as Escape
        - meta: CapsLock acts as Meta/Super
        - escape-meta: Tap for Escape, hold for Meta
        - ctrl: CapsLock acts as Control
        - none: Leave CapsLock unchanged
      '';
    };

    swapEscapeCapsLock = mkOption {
      type = types.bool;
      default = true;
      description = "Make Escape act as CapsLock (when capsLockBehavior is not 'none')";
    };

    extraSettings = mkOption {
      type = types.attrs;
      default = {};
      description = "Extra keyd settings";
    };

    plainUsers = mkOption {
      type = types.listOf types.str;
      default = [];
      example = ["liz"];
      description = ''
        Users who get a stock Caps Lock / Escape while their session is the
        active one on seat0. A root service follows logind's active session and
        swaps keyd's bindings at runtime, so these users never need access to
        the keyd socket (which would let them inject input anywhere).
      '';
    };
  };

  config = mkIf cfg.enable {
    systemd.services.keyd-per-user = mkIf (cfg.plainUsers != []) {
      description = "Switch keyd remaps by the active seat0 user";
      wantedBy = ["multi-user.target"];
      after = ["keyd.service" "systemd-logind.service"];
      # Restarting keyd drops runtime bindings; restart with it to reapply.
      partOf = ["keyd.service"];
      path = [config.services.keyd.package pkgs.systemd pkgs.glib.bin];
      serviceConfig = {
        Restart = "always";
        RestartSec = 2;
      };
      script = ''
        plain=" ${concatStringsSep " " cfg.plainUsers} "
        current=""

        apply() {
          sid=$(loginctl show-seat seat0 -p ActiveSession --value 2>/dev/null || true)
          user=""
          [ -n "$sid" ] && user=$(loginctl show-session "$sid" -p Name --value 2>/dev/null || true)
          if [[ "$plain" == *" $user "* ]]; then want=plain; else want=remap; fi
          [ "$want" = "$current" ] && return 0
          if [ "$want" = plain ]; then
            bindings=(reset capslock=capslock esc=esc)
          else
            bindings=(reset)
          fi
          # keyd's socket can lag its start; retry briefly.
          for _ in $(seq 20); do
            if keyd bind "''${bindings[@]}" >/dev/null 2>&1; then
              current=$want
              echo "active user '$user': $want keys"
              return 0
            fi
            sleep 0.5
          done
          echo "failed to apply $want keys for '$user'" >&2
        }

        # The leading echo applies the state once at startup.
        { echo ActiveSession
          gdbus monitor --system --dest org.freedesktop.login1 \
            --object-path /org/freedesktop/login1/seat/seat0
        } | while read -r line; do
          case "$line" in *ActiveSession*) apply ;; esac
        done
      '';
    };

    services.keyd = {
      enable = true;
      keyboards = {
        default = {
          ids = ["*"];
          settings = mkMerge [
            {
              main = mkMerge [
                (mkIf (cfg.capsLockBehavior == "escape") {
                  capslock = "esc";
                })
                (mkIf (cfg.capsLockBehavior == "meta") {
                  capslock = "meta";
                })
                (mkIf (cfg.capsLockBehavior == "escape-meta") {
                  capslock = "overload(meta, esc)";
                })
                (mkIf (cfg.capsLockBehavior == "ctrl") {
                  capslock = "ctrl";
                })
                (mkIf (cfg.swapEscapeCapsLock && cfg.capsLockBehavior != "none") {
                  esc = "overload(esc, capslock)";
                })
              ];
            }
            cfg.extraSettings
          ];
        };
      };
    };
  };
}
