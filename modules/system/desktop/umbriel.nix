# Umbriel compositor configuration (noctalia-dev/umbriel)
{
  config,
  lib,
  inputs,
  ...
}:
with lib; let
  cfg = config.mySystem.desktop.umbriel;
in {
  # Upstream module: installs umbriel, registers the "Umbriel" session
  # (start-umbriel), and sets up xdg-desktop-portal-umbriel. Inert until
  # programs.umbriel.enable is set.
  imports = [inputs.umbriel.nixosModules.default];

  options.mySystem.desktop.umbriel = {
    enable = mkEnableOption "Umbriel Wayland compositor";

    setAsDefault = mkOption {
      type = types.bool;
      default = false;
      description = "Set Umbriel as the default session";
    };
  };

  config = mkIf cfg.enable {
    # Ensure desktop common is enabled
    mySystem.desktop.enable = mkDefault true;

    programs.umbriel.enable = true;

    # Upstream ships share/xdg-desktop-portal/umbriel-portals.conf, but the
    # generic /etc/xdg/xdg-desktop-portal/portals.conf from desktop/common.nix
    # is searched first and wins (gnome default, gtk FileChooser). Writing
    # the desktop-specific file to /etc/xdg restores upstream's preferences
    # for the Umbriel session only. Luciole's picker falls back to gtk when
    # it isn't installed.
    xdg.portal.config.umbriel = {
      default = ["umbriel" "gtk"];
      "org.freedesktop.impl.portal.FileChooser" = ["luciole" "gtk"];
    };

    # Session file is share/wayland-sessions/umbriel.desktop
    services.displayManager.defaultSession = mkIf cfg.setAsDefault "umbriel";
  };
}
