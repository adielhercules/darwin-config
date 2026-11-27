# omp (Oh My Pi) — the binary is installed via Homebrew
# (can1357/tap/omp) at /opt/homebrew/bin/omp; see
# nix/darwin/profiles/defaults.nix and nix/options/omp.nix.
{
  config,
  lib,
  lcars,
  ...
}:
lib.mkIf lcars.omp.enable {
  # leaf (terminal viewer) hard-codes its agent list and has no `omp` entry,
  # but it does know `pi` (omp is a pi fork) and finds agent binaries in
  # ~/.local/bin. Expose omp there as `pi` so `leaf agents` can pick/spawn it.
  home.file.".local/bin/pi".source = config.lib.file.mkOutOfStoreSymlink "/opt/homebrew/bin/omp";
}
