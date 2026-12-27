# Home Manager configuration for liz on fw-laptop
# Desktop choice is made at the login screen; any session enabled under
# mySystem.desktop in ../configuration.nix is available to her.
{
  pkgs,
  lib,
  ...
}: let
  # Pinned at build time so adding the remote works without network at login.
  flathubRepo = pkgs.fetchurl {
    url = "https://dl.flathub.org/repo/flathub.flatpakrepo";
    sha256 = "0fm0zvlf4fipqfhazx3jdx1d8g0mvbpky1rh6riy3nb11qjxsw9k";
  };
in {
  home.username = "liz";
  home.stateVersion = "24.11";

  home.packages = with pkgs; [
    google-chrome
    zoom-us
  ];

  # Per-user Flathub remote so COSMIC Store can install apps into her own
  # account. A system-wide remote would need an admin password she doesn't have.
  home.activation.flathubRemote = lib.hm.dag.entryAfter ["writeBoundary"] ''
    run ${pkgs.flatpak}/bin/flatpak remote-add --user --if-not-exists \
      flathub ${flathubRepo}
  '';
}
