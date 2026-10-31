# Fingerprint authentication configuration
# Enables password OR fingerprint for sudo, login, ly, hyprlock, and polkit.
# After rebuilding, enroll with: fprintd-enroll <username>
{
  config,
  lib,
  pkgs,
  ...
}:
with lib; let
  cfg = config.mySystem.fingerprint;
in {
  options.mySystem.fingerprint = {
    enable = mkEnableOption "fingerprint authentication (Goodix TOD)";
  };

  config = mkIf cfg.enable {
    # fprintd with the nonfree Goodix TOD driver (Framework 13 AMD)
    services.fprintd = {
      enable = true;
      tod = {
        enable = true;
        driver = pkgs.libfprint-2-tod1-goodix;
      };
    };

    # PAM: fingerprint is tried first (sufficient); falls through to password on
    # timeout/failure — giving true OR behaviour like macOS / omarchy.
    security.pam.services = {
      login.fprintAuth = true;     # TTY login
      sudo.fprintAuth = true;      # sudo at the terminal
      polkit-1.fprintAuth = true;  # GUI privilege prompts
      ly.fprintAuth = true;        # ly display manager
      hyprlock.fprintAuth = true;  # hyprlock screen locker
    };
  };
}
