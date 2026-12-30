# Miscellaneous development tools used on every machine
{pkgs}:
with pkgs; [
  # Languages
  lua

  # Language servers (note: most LSPs live in nvim/flake.nix)
  yaml-language-server # useful in CLI context (e.g. CI scripts)
  typos-lsp

  # AI/CLI tools
  claude-code

  # Protobuf & API
  protobuf_33

  # Containers / GitOps
  crane
  fluxcd

  # Debugging & build
  clang-tools
  gdb
  lldb
  nix-output-monitor

  # Networking
  nmap
  wget

  # Other
  slides
]
