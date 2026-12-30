# Personal-only packages (combined with shared in ./default.nix)
{packages}:
with packages.personal;
  zig
  ++ haskell
  ++ ansible
  ++ desktop
  ++ misc-linux
  ++ personal-misc
