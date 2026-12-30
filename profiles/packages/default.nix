# Package sets aggregator, grouped by the profile they belong to:
#   shared/   - installed on every machine (included in both work and personal)
#   work/     - work machine only
#   personal/ - personal machine only
#
# BOUNDARY RULE:
#   This flake (profiles/) owns: language runtimes, dev/cloud CLI tools, desktop apps
#   nvim/flake.nix owns:        neovim, LSP servers, formatters, linters, editor tools
#
# EXCEPTION: languages with compiler ABI coupling (Haskell, Rust) must have their
#   LSP server here alongside their compiler — NOT in nvim/flake.nix.
#   Both must come from the same pkgs instance or you get ABI mismatches.
#
# When adding a new tool, ask: "Do I need this outside of neovim?"
#   YES → put it here    NO → put it in nvim/flake.nix
# Does the LSP need to match compiler ABI? → put BOTH here
{pkgs}: let
  imp = file: import file {inherit pkgs;};
in {
  shared = {
    cli = imp ./shared/cli.nix;
    go = imp ./shared/go.nix;
    python = imp ./shared/python.nix;
    rust = imp ./shared/rust.nix;
    web = imp ./shared/web.nix;
    nix = imp ./shared/nix.nix;
    workflow = imp ./shared/workflow.nix;
    kubernetes = imp ./shared/kubernetes.nix;
    dev-misc = imp ./shared/dev-misc.nix;
  };

  work = {
    terraform = imp ./work/terraform.nix;
    work-misc = imp ./work/work-misc.nix;
  };

  personal = {
    zig = imp ./personal/zig.nix;
    haskell = imp ./personal/haskell.nix;
    ansible = imp ./personal/ansible.nix;
    desktop = imp ./personal/desktop.nix;
    misc-linux = imp ./personal/misc-linux.nix;
    meshtastic = imp ./personal/meshtastic.nix; # defined but not in the personal profile
    personal-misc = imp ./personal/personal-misc.nix;
  };
}
