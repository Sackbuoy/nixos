# Container runtime configuration module
{
  config,
  lib,
  pkgs,
  ...
}:
with lib; let
  cfg = config.mySystem.containers;
in {
  options.mySystem.containers = {
    enable = mkEnableOption "container runtime";

    backend = mkOption {
      type = types.enum ["podman" "docker"];
      default = "docker";
      description = "Container backend to use";
    };

    dockerCompat = mkOption {
      type = types.bool;
      default = true;
      description = "Enable Docker CLI compatibility (for Podman)";
    };
  };

  config = mkIf cfg.enable {
    virtualisation = {
      docker = {
        enable = cfg.backend == "docker";
        # Start dockerd on first use (docker.socket) instead of at boot.
        # Note: containers with a restart policy won't come back on boot.
        enableOnBoot = false;
        # Weekly `docker system prune`: stopped containers, unused networks,
        # build cache, and images no container has used for a week.
        # Volumes are kept (allVolumes stays off).
        autoPrune = {
          enable = true;
          dates = "weekly";
          flags = ["--all" "--filter" "until=168h"];
        };
      };

      podman = mkIf (cfg.backend == "podman") {
        enable = true;
        dockerCompat = cfg.dockerCompat;
      };

      incus = {
        ui.enable = true;
        enable = true;
        # Start incusd on first use (incus.socket) instead of at boot
        socketActivation = true;
        preseed = {};
      };
    };
  };
}
