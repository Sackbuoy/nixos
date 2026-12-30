# Other languages and miscellaneous development tools
{pkgs}:
with pkgs; [
  # Languages
  # rustup moved to rust.nix
  beamPackages.elixir
  lua

  # Language servers (note: most LSPs live in nvim/flake.nix)
  # bash-language-server  # in nvim flake
  # lua-language-server   # in nvim flake
  yaml-language-server # useful in CLI context (e.g. CI scripts), also in nvim flake if needed
  # elixir-ls
  # protobuf-language-server
  typos-lsp

  # AI/CLI tools
  claude-code

  # Protobuf & API
  # buf  # in nvim flake
  crossplane-cli
  protobuf_33

  # Observability
  vector
  opentelemetry-collector

  # Database
  postgresql
  lazysql
  dynein

  # Other utilities
  clang-tools
  wget
  yazi

  # Fun/Learning
  typioca
  pacvim

  steel

  slides

  nmap
  wireguard-tools
  wireguard-go
  wireguard-ui

  otel-cli

  cliamp

  k9s
  opentelemetry-collector-contrib
  bottom

  crane
  fluxcd

  haskellPackages.runghc
  fluxcd
  feh

  gdb
  lldb

  nix-output-monitor
  _1password-cli

  localsend
  tor-browser
  proton-pass-cli
]
