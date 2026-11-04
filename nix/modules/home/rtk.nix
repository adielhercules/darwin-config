{ lib, lcars, ... }:
{
  # Run rtk init after every rebuild to keep AI tool hooks up to date.
  # Both commands are idempotent.
  #
  # Uses the absolute Homebrew path directly rather than `command -v rtk`,
  # because home-manager's activation script runs with its own hardcoded
  # minimal PATH that does not include `/opt/homebrew/bin` — a PATH-based
  # lookup silently no-ops instead of erroring, hiding the failure.
  #
  # rtk's opencode plugin only emits v1-compatible plugin code, so it must
  # only be installed when opencode v1 is the active target — i.e. skip it
  # once opencode2 is enabled (see nix/options/opencode.nix,
  # lcars.opencode2.enable).
  home.activation.rtkInitOpencode = lib.mkIf (!lcars.opencode2.enable) (
    lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      if [ -x /opt/homebrew/bin/rtk ]; then
        run /opt/homebrew/bin/rtk init -g --opencode --auto-patch
      fi
    ''
  );

  home.activation.rtkInitCopilot = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    if [ -x /opt/homebrew/bin/rtk ]; then
      run /opt/homebrew/bin/rtk init -g --copilot --auto-patch
    fi
  '';
}
