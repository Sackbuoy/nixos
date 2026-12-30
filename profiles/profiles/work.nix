# Work-only packages (combined with shared in ./default.nix)
{packages}:
with packages.work;
  terraform
  ++ work-misc
