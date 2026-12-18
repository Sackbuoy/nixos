# Common Wayland desktop configuration
{
  config,
  lib,
  pkgs,
  ...
}:
with lib; let
  cfg = config.mySystem.desktop;
in {
  options.mySystem.desktop = {
    enable = mkEnableOption "Wayland desktop environment";

    defaultBrowser = mkOption {
      type = types.str;
      default = "zen.desktop";
      description = "Default browser desktop file";
    };

    defaultFileManager = mkOption {
      type = types.str;
      default = "org.gnome.Nautilus.desktop";
      description = "Default file manager desktop file (handles inode/directory)";
    };

    defaultEmailClient = mkOption {
      type = types.str;
      default = "proton-mail.desktop";
      description = "Default email client file";
    };
  };

  config = mkIf cfg.enable {
    # Security requirements for Wayland compositors
    security.polkit.enable = true;

    # X server (still needed for XWayland)
    services.xserver.enable = true;

    # Touchpad support
    services.libinput.enable = true;

    # Power management
    services.upower.enable = true;

    environment.systemPackages = [pkgs.vlc];

    # XDG portal configuration
    xdg = {
      mime.defaultApplications = {
        "text/html" = cfg.defaultBrowser;
        "x-scheme-handler/http" = cfg.defaultBrowser;
        "x-scheme-handler/https" = cfg.defaultBrowser;
        "x-scheme-handler/about" = cfg.defaultBrowser;
        "x-scheme-handler/unknown" = cfg.defaultBrowser;

        "x-scheme-handler/mailto" = cfg.defaultEmailClient;
        "x-scheme-handler/proton-inbox" = cfg.defaultEmailClient;

        # claude:// deep links (Claude Desktop sign-in "Open Claude" button).
        # claude-desktop is installed via `nix profile`, which doesn't build a
        # mimeinfo.cache, so its MimeType= alone isn't picked up.
        "x-scheme-handler/claude" = "claude-desktop.desktop";

        "inode/directory" = cfg.defaultFileManager;

        "video/mp4" = "mpv.desktop";
        "video/x-matroska" = "mpv.desktop";
        "video/webm" = "mpv.desktop";
        "video/x-msvideo" = "mpv.desktop";
      };

      portal = {
        enable = true;
        extraPortals = with pkgs; [
          xdg-desktop-portal-gnome
          xdg-desktop-portal-gtk
        ];
        config.common = {
          default = "gnome";
          "org.freedesktop.impl.portal.FileChooser" = "gtk";
        };
      };
    };
  };
}
