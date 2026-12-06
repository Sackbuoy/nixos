# Home Manager configuration for cameronkientz on macOS
{
  pkgs,
  config,
  ...
}: {
  home.stateVersion = "24.05";

  # Enable all shared modules
  myHome = {
    # Shell configuration
    shell = {
      enable = true;
      zsh = {
        enableTmuxAutostart = true;
        enableKrew = true;
        enableKubectlCompletion = false; # kubectl not always available on macOS
        enableMise = true;
        extraPath = [
          "${config.home.homeDirectory}/.local/bin" # uv tools
          "${config.home.homeDirectory}/.cargo/bin" # tree-sitter etc
        ];
        extraInitContent = ''
          export NOTES_CONFIG=${config.home.homeDirectory}/.note-rs/config.yaml

          # Go private modules
          GOPRIVATE=gitlab.com/realm-security,buf.build/gen/go

          # UV development
          UV_ENV_FILE=.env

          # Claude API key
          source ~/.creds/claude

          export GITLAB_TOKEN=$(cat ~/.creds/gitlab-pat.txt)
          eval "$(pay-respects zsh --alias)"
        '';
      };
    };

    # Git with conditional includes for work/personal
    git = {
      enable = true;
      userName = "Sackbuoy";
      userEmail = "cameronkientz@proton.me";
      enableLfs = true;
      enableCredentialStore = true;
      # Sign personal commits everywhere by default
      signing = {
        enable = true;
        key = "~/.ssh/id_ed25519.pub";
        format = "ssh";
      };
      conditionalIncludes = [
        {
          # Work (GitLab): work identity, no signing
          condition = "gitdir:~/Dev/workin/realm/";
          contents = {
            commit.gpgsign = false;
            tag.gpgsign = false;
            user = {
              name = "Cameron Kientz";
              email = "cameron@realm.security";
            };
          };
        }
      ];
    };

    # Herdr agent harness
    herdr.enable = true;

    # Terminals
    terminal.ghostty.enable = true;

    # Tmux with macOS-specific settings
    tmux = {
      enable = true;
      enableImagePassthrough = true;
      enableVimNavigator = true;
      enableSmartSplits = true;
      rightPlugins = "battery network time";
      leftPlugins = "git kube";
      extraConfig = ''
        # macOS: use Nix-managed zsh
        set -g default-command "${pkgs.zsh}/bin/zsh"

        # tmux2k display options
        set -g @tmux2k-show-powerline true
        set -g @tmux2k-show-flags true
        set -g @tmux2k-military-time true
      '';
    };

    # Directory navigation
    zoxide.enable = true;

    # Kubectl helper scripts
    scripts.kubectl.enable = true;
  };

  # Additional packages
  home.packages = with pkgs; [
    maple-mono.NF
    git-lfs
    bat
    eza
    pay-respects
  ];

  # Session variables
  home.sessionVariables = {
    VISUAL = "nvim";
    EDITOR = "nvim";
  };

  programs.home-manager.enable = true;
}
