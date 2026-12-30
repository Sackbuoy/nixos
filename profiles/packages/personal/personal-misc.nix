# Personal-only tools
{pkgs}:
with pkgs; [
  # Languages
  beamPackages.elixir
  steel

  # Database
  postgresql
  lazysql

  # File management / monitoring
  yazi
  bottom
  feh

  # Networking / privacy
  wireguard-tools
  wireguard-go
  wireguard-ui
  tor-browser
  localsend
  proton-pass-cli

  # Fun/Learning
  typioca
  pacvim
  cliamp
]
