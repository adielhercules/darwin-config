# omp (Oh My Pi) — the binary is installed via Homebrew
# (can1357/tap/omp) at /opt/homebrew/bin/omp; see
# nix/darwin/profiles/defaults.nix and nix/options/omp.nix.
{
  lib,
  lcars,
  ...
}:
lib.mkIf lcars.omp.enable {
  # Placeholder: future omp configuration (home.file entries, env vars).
}
