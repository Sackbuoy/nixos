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

    # Session file is share/wayland-sessions/umbriel.desktop
    services.displayManager.defaultSession = mkIf cfg.setAsDefault "umbriel";
  };
}
