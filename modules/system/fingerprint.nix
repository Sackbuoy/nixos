# Fingerprint authentication: password OR fingerprint at the same prompt.
#
# Uses pam-fprint-grosshack, which prompts for a password while listening for a
# fingerprint in parallel; whichever arrives first wins. If the fingerprint
# times out or fails, it falls through to a regular password prompt.
#
# After rebuilding, enroll with: fprintd-enroll
{
  config,
  lib,
  pkgs,
  ...
}:
with lib; let
  cfg = config.mySystem.fingerprint;
  grosshack = pkgs.callPackage ./pam-fprint-grosshack.nix {};

  # Insert grosshack just before pam_unix. pam_unix already has try_first_pass,
  # so a typed password is handed straight to it.
  grosshackRule = service: {
    order = config.security.pam.services.${service}.rules.auth.unix.order - 10;
    control = "sufficient";
    modulePath = "${grosshack}/lib/security/pam_fprintd_grosshack.so";
    # seconds per fingerprint attempt (parser patched to allow up to 6 digits).
    # Once it expires the module gives up and only the password works until
    # the PAM conversation restarts -- noctalia's lock screen never restarts
    # it on its own, so this must outlast how long the screen stays locked.
    settings.timeout = cfg.timeout;
  };
in {
  options.mySystem.fingerprint = {
    enable = mkEnableOption "fingerprint authentication (password OR fingerprint)";

    services = mkOption {
      type = types.listOf types.str;
      default = ["sudo" "polkit-1" "noctalia"];
      description = ''
        PAM services that accept a fingerprint in parallel with the password.
        Don't add "login": ly substacks it, which would enable fingerprint at
        the display manager. "noctalia" is a dedicated service for the
        noctalia lock screen (see NOCTALIA_PAM_SERVICE below).
      '';
    };

    timeout = mkOption {
      type = types.ints.between 10 999999;
      default = 86400; # 24h
      description = "Seconds to wait for a fingerprint before falling back to password only.";
    };
  };

  config = mkIf cfg.enable {
    # Framework 13 AMD sensor (Goodix 27c6:609c) is supported by mainline
    # libfprint (goodixmoc) -- the TOD Goodix driver does NOT support it.
    #
    # fprintd is wired up by hand rather than via services.fprintd.enable,
    # because that option also turns on stock pam_fprintd (fprintAuth) for
    # every PAM service, including the ly display manager. ly stays
    # password-only so the password can unlock KWallet at login.
    # nixos-hardware's framework profile sets it with mkDefault, so force it
    # off here.
    services.fprintd.enable = false;
    services.dbus.packages = [pkgs.fprintd];
    systemd.packages = [pkgs.fprintd];
    environment.systemPackages = [pkgs.fprintd];

    security.pam.services = genAttrs cfg.services (service: {
      rules.auth.fprintd-grosshack = grosshackRule service;
    });

    # noctalia's lock screen defaults to the "login" PAM service; point it at
    # its own service instead so "login" (and ly, which substacks it) stay
    # password-only.
    environment.sessionVariables = mkIf (elem "noctalia" cfg.services) {
      NOCTALIA_PAM_SERVICE = "noctalia";
    };
  };
}
