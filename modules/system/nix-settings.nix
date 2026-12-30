# Nix daemon and flake settings module
{
  config,
  lib,
  pkgs,
  ...
}:
with lib; let
  cfg = config.mySystem.nix;
in {
  options.mySystem.nix = {
    enableFlakes = mkOption {
      type = types.bool;
      default = true;
      description = "Enable flakes and nix-command experimental features";
    };

    gc = {
      enable = mkOption {
        type = types.bool;
        default = true;
        description = "Enable automatic garbage collection";
      };

      frequency = mkOption {
        type = types.str;
        default = "daily";
        description = "How often to run garbage collection";
      };

      olderThan = mkOption {
        type = types.str;
        default = "7d";
        description = "Delete generations older than this";
      };

      keep = mkOption {
        type = types.int;
        default = 3;
        description = "Always keep at least this many generations of each profile";
      };
    };

    optimise = mkOption {
      type = types.bool;
      default = true;
      description = "Deduplicate the Nix store weekly (hard-links identical files)";
    };

    flake = mkOption {
      type = types.nullOr types.str;
      default = null;
      description = "Path to this flake, exported as NH_FLAKE so `nh os switch` needs no argument";
      example = "/home/me/.config/nixos";
    };

    trustedUsers = mkOption {
      type = types.listOf types.str;
      default = [];
      description = "Users to add to trusted-users";
      example = ["root" "myuser"];
    };

    allowUnfree = mkOption {
      type = types.bool;
      default = true;
      description = "Allow unfree packages";
    };
  };

  config = {
    # Garbage collection runs through nh rather than nix.gc: `nh clean all`
    # also prunes user profiles (home-manager, `nix profile`) under
    # ~/.local/state, which root's nix-collect-garbage never touches, and
    # stale gcroots (result links, direnv). It also runs the GC afterwards.
    programs.nh = {
      enable = true;
      flake = cfg.flake;
      clean = mkIf cfg.gc.enable {
        enable = true;
        dates = cfg.gc.frequency;
        extraArgs = "--keep-since ${cfg.gc.olderThan} --keep ${toString cfg.gc.keep}";
      };
    };

    nix = mkMerge [
      {
        optimise = {
          automatic = cfg.optimise;
          dates = ["weekly"];
        };
      }

      (mkIf cfg.enableFlakes {
        extraOptions = ''
          experimental-features = nix-command flakes
        '';
      })

      (mkIf (cfg.trustedUsers != []) {
        settings.trusted-users = cfg.trustedUsers;
      })
    ];

    nixpkgs.config.allowUnfree = cfg.allowUnfree;
  };
}
