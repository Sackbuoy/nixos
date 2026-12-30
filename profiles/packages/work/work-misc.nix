# Work-only tools
{pkgs}:
with pkgs; [
  crossplane-cli
  dynein

  # Observability
  vector
  opentelemetry-collector
  opentelemetry-collector-contrib
  otel-cli

  _1password-cli
]
