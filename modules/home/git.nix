# Git configuration module
{
  config,
  lib,
  pkgs,
  ...
}:
with lib; let
  cfg = config.myHome.git;
in {
  options.myHome.git = {
    enable = mkEnableOption "git configuration";

    userName = mkOption {
      type = types.str;
      default = "Sackbuoy";
      description = "Git user name";
    };

    userEmail = mkOption {
      type = types.str;
      default = "cameronkientz@proton.me";
      description = "Git user email";
    };

    signing = {
      enable = mkOption {
        type = types.bool;
        default = false;
        description = "Enable commit signing";
      };

      key = mkOption {
        type = types.nullOr types.str;
        default = null;
        description = "Signing key path (e.g., ~/.ssh/id_ed25519.pub)";
        example = "~/.ssh/id_ed25519.pub";
      };

      format = mkOption {
        type = types.enum ["ssh" "gpg"];
        default = "ssh";
        description = "Signing format (ssh or gpg)";
      };

      allowedSigners = mkOption {
        type = types.listOf types.str;
        # Public keys registered on GitHub (cam-framework, Mac, cam-desktop)
        default = [
          "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIKVZmpvAv0jIyJHadj91v0xv78uXbQ/ReNRmoyMmu253"
          "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDTYYDi8lyfmCVW23Nw8fxXn72CuG+i68FP4PckppKo3"
        ];
        description = "SSH public keys trusted for userEmail when verifying signatures locally (git log --show-signature)";
      };
    };

    enableDelta = mkOption {
      type = types.bool;
      default = true;
      description = "Enable delta for better diffs";
    };

    enableLfs = mkOption {
      type = types.bool;
      default = false;
      description = "Enable Git LFS support";
    };

    enableCredentialStore = mkOption {
      type = types.bool;
      default = false;
      description = "Enable credential helper store (for macOS)";
    };

    conditionalIncludes = mkOption {
      type = types.listOf types.attrs;
      default = [];
      description = "Conditional git config includes based on directory";
      example = [
        {
          condition = "gitdir:~/work/";
          contents = {
            user.email = "work@company.com";
          };
        }
      ];
    };

    extraConfig = mkOption {
      type = types.attrs;
      default = {};
      description = "Extra git configuration";
    };
  };

  config = mkIf cfg.enable {
    # Helper to generate a key and register it on GitHub for auth + signing
    home.file."${config.home.homeDirectory}/.bin/git-signing-setup" = mkIf cfg.signing.enable {
      source = ./scripts/git-signing-setup.sh;
      executable = true;
    };

    xdg.configFile."git/allowed_signers" = mkIf (cfg.signing.enable && cfg.signing.format == "ssh") {
      text = concatMapStrings (key: "${cfg.userEmail} namespaces=\"git\" ${key}\n") cfg.signing.allowedSigners;
    };

    programs.delta = mkIf cfg.enableDelta {
      enable = true;
      enableGitIntegration = true;
    };

    programs.git = {
      enable = true;

      lfs.enable = cfg.enableLfs;

      includes = cfg.conditionalIncludes;

      settings = mkMerge [
        # SSH URL rewriting
        {
          url = {
            "ssh://git@github.com" = {
              insteadOf = "https://github.com";
            };
          };

          aliases = {
            co = "checkout";
          };
          user = {
            name = cfg.userName;
            email = cfg.userEmail;
          };

          # Large file support
          http.postBuffer = 524288000; # 500MB

          # Push behavior
          push.autoSetupRemote = true;

          # Default branch
          init.defaultBranch = "main";

          # Merge/diff settings
          merge.conflictstyle = "zdiff3";
          diff.colorMoved = "default";

          # Reuse recorded conflict resolutions
          rerere = {
            enabled = true;
            autoupdate = true;
          };
        }

        # Signing configuration
        (mkIf cfg.signing.enable {
          commit.gpgsign = true;
          gpg.format = cfg.signing.format;
          user.signingkey = cfg.signing.key;
        })
        (mkIf (cfg.signing.enable && cfg.signing.format == "ssh") {
          gpg.ssh.allowedSignersFile = "${config.xdg.configHome}/git/allowed_signers";
        })

        # Credential helper
        (mkIf cfg.enableCredentialStore {
          credential.helper = "store";
        })

        # User-provided extra config
        cfg.extraConfig
      ];
    };
  };
}
