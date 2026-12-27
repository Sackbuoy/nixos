# COSMIC desktop environment (System76)
{
  config,
  lib,
  pkgs,
  ...
}:
with lib; let
  cfg = config.mySystem.desktop.cosmic;

  installScript = pkgs.writeShellApplication {
    name = "flatpak-bundle-install";
    runtimeInputs = [config.services.flatpak.package pkgs.zenity pkgs.coreutils];
    text = ''
      file="''${1:?usage: flatpak-bundle-install FILE.flatpak}"
      name=$(basename "$file")

      zenity --question --title="Install app" --ok-label="Install" \
        --no-markup --text="Install $name for your account?" || exit 0

      log=$(mktemp)
      trap 'rm -f "$log" "$log.rc"' EXIT
      # The subshell prints nothing, so the bar pulses until flatpak exits.
      # The bundle's runtime comes from Flathub (or the repo it names).
      (
        rc=0
        flatpak install --user --bundle --assumeyes --noninteractive \
          "$file" >"$log" 2>&1 || rc=$?
        echo "$rc" >"$log.rc"
      ) | zenity --progress --pulsate --auto-close --no-cancel \
        --title="Install app" --no-markup --text="Installing $name..." || true

      if [ "$(cat "$log.rc" 2>/dev/null)" = 0 ]; then
        zenity --info --title="Install app" --no-markup \
          --text="$name is installed. Find it in the app library."
      else
        msg="Couldn't install $name:"$'\n\n'"$(tail -n 15 "$log")"
        zenity --error --title="Install app" --no-markup --text="$msg"
        exit 1
      fi
    '';
  };

  flatpakBundleInstaller = pkgs.symlinkJoin {
    name = "flatpak-bundle-installer";
    paths = [
      installScript
      (pkgs.makeDesktopItem {
        name = "flatpak-bundle-installer";
        desktopName = "Install Flatpak App";
        exec = "flatpak-bundle-install %f";
        icon = "system-software-install";
        mimeTypes = ["application/vnd.flatpak"];
        noDisplay = true;
      })
    ];
  };
in {
  options.mySystem.desktop.cosmic = {
    enable = mkEnableOption "COSMIC desktop environment";

    setAsDefault = mkOption {
      type = types.bool;
      default = false;
      description = "Set COSMIC as the default session";
    };

    defaultApplications = mkOption {
      type = types.attrsOf (types.listOf types.str);
      default = {};
      example = {"x-scheme-handler/https" = ["google-chrome.desktop" "zen.desktop"];};
      description = ''
        Default apps for the COSMIC session only, on top of COSMIC's own list
        (COSMIC Files, Player, Edit, ...). Listed in order of preference; an
        app that isn't installed for the user is skipped. A user's own choices
        in COSMIC Settings still take precedence.
      '';
    };
  };

  config = mkIf cfg.enable {
    # Ensure desktop common is enabled
    mySystem.desktop.enable = mkDefault true;

    # Upstream module: installs the COSMIC core apps and registers the
    # "COSMIC" session (cosmic-session). The cosmic-greeter display manager
    # is a separate option and stays off; the existing greeter lists it.
    services.desktopManager.cosmic.enable = true;

    # COSMIC Store installs apps through Flatpak; the upstream module only
    # adds cosmic-store when Flatpak is enabled. Users still need a Flathub
    # remote (see the user's home config).
    services.flatpak.enable = mkDefault true;

    # The generic portals.conf from desktop/common.nix (gnome default, gtk
    # FileChooser) is searched before the cosmic-portals.conf shipped by
    # xdg-desktop-portal-cosmic, so restate upstream's preferences in /etc/xdg
    # for the COSMIC session only.
    xdg.portal.config.cosmic = {
      default = ["cosmic" "gtk"];
      "org.freedesktop.impl.portal.Secret" = ["gnome-keyring"];
    };

    # COSMIC Store opens .flatpakref links but not downloaded .flatpak
    # bundles, so nothing handles a double-click on one. This installs the
    # bundle into the user's own account (no admin password) with a
    # confirm / progress / result dialog.
    environment.systemPackages = [flatpakBundleInstaller];

    mySystem.desktop.cosmic.defaultApplications = {
      # COSMIC's list points PDFs at Evince, which isn't installed
      "application/pdf" = mkDefault ["com.system76.CosmicReader.desktop"];
      "application/vnd.flatpak" = mkDefault ["flatpak-bundle-installer.desktop"];
    };

    # COSMIC ships share/applications/cosmic-mimeapps.list, but the system
    # /etc/xdg/mimeapps.list from desktop/common.nix is read before it, so in
    # COSMIC folders would still open in Luciole, videos in mpv, etc. A copy
    # in /etc/xdg is read first in the COSMIC session only, with our
    # overrides swapped in. Types it doesn't list fall through to the system
    # defaults (e.g. mailto).
    environment.etc."xdg/cosmic-mimeapps.list".source = let
      overrides = cfg.defaultApplications;
      keyPattern = concatMapStringsSep "|" escapeRegex (attrNames overrides);
      lines = concatStringsSep "\n" (mapAttrsToList (k: v: "${k}=${concatStringsSep ";" v};") overrides);
    in
      pkgs.runCommand "cosmic-mimeapps.list" {} ''
        # (# as delimiter: MIME types contain /)
        ${
          if overrides == {}
          then "cat"
          else "sed -E -e '\\#^(${keyPattern})=#d'"
        } \
          ${pkgs.cosmic-session}/share/applications/cosmic-mimeapps.list > $out
        cat >> $out <<'EOF'
        ${lines}
        EOF
      '';

    # Session file is share/wayland-sessions/cosmic.desktop
    services.displayManager.defaultSession = mkIf cfg.setAsDefault "cosmic";
  };
}
