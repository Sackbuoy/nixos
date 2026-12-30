# Profile definitions
# shared is a base list; work and personal each include it, so a machine
# installs exactly one profile (no collisions between installed profiles).
{packages}: let
  shared = import ./shared.nix {inherit packages;};
in {
  inherit shared;
  work = shared ++ import ./work.nix {inherit packages;};
  personal = shared ++ import ./personal.nix {inherit packages;};
}
