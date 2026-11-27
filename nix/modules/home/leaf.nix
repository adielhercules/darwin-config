# leaf (https://leaf.dipxsy.app) is installed via Homebrew, gated on
# lcars.rex.enable; see nix/darwin/profiles/defaults.nix.
{
  config,
  lib,
  lcars,
  ...
}:
let
  dataDir = "${config.home.homeDirectory}/.local/share/leaf";
in
lib.mkIf lcars.rex.enable {
  # leaf was once run as root (e.g. under sudo), leaving its data dir and
  # leaf.db root-owned; every later write then fails with "attempt to write a
  # readonly database". Home-manager activation runs as the user, who cannot
  # chown or edit inside that dir but can rename it, because the parent
  # (~/.local/share) is user-owned. So: move the root-owned dir aside and
  # recreate it user-owned, carrying over the (world-readable) database. The
  # renamed copy stays behind as leaf.root-owned.<timestamp>; removing it needs
  # sudo. Once the dir is user-owned this is a no-op.
  home.activation.fixLeafDataOwnership = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    leaf_dir=${lib.escapeShellArg dataDir}
    if [ -d "$leaf_dir" ] && [ ! -O "$leaf_dir" ]; then
      leaf_aside="$leaf_dir.root-owned.$(date +%Y%m%d%H%M%S)"
      run mv "$leaf_dir" "$leaf_aside"
      run mkdir -p "$leaf_dir"
      if [ -f "$leaf_aside/leaf.db" ]; then
        run cp "$leaf_aside/leaf.db" "$leaf_dir/leaf.db"
      fi
    fi
  '';
}
