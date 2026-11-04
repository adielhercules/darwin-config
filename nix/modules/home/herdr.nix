{
  lib,
  lcars,
  ...
}:
lib.mkIf lcars.herdr.enable {
  home.activation = {
    # Symlink ~/.config/herdr/config.toml straight to the live repo
    # checkout (not the Nix store copy that `files`/xdg.configFile.source
    # would resolve to — flake inputs are snapshotted into the store, so
    # a store-backed symlink would never see herdr's own runtime writes).
    # herdr edits this file at runtime (onboarding flag, Settings-UI
    # theme tweaks, etc.); symlinking to the tracked checkout path means
    # those edits land directly in git, so `git status`/`git diff` in
    # this repo shows exactly what herdr changed.
    #
    # Assumes the repo is checked out at ~/darwin-config, matching this
    # machine's actual layout. If a prior run already seeded a plain
    # (non-symlink) config.toml, it's backed up once to config.toml.bak
    # rather than silently discarded.
    herdrConfig = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      HERDR_LIVE_CONFIG="$HOME/darwin-config/config/herdr/config.toml"
      HERDR_CONFIG_DIR="$HOME/.config/herdr"
      HERDR_CONFIG_FILE="$HERDR_CONFIG_DIR/config.toml"

      run mkdir -p "$HERDR_CONFIG_DIR"

      if [ -e "$HERDR_CONFIG_FILE" ] && [ ! -L "$HERDR_CONFIG_FILE" ]; then
        run mv "$HERDR_CONFIG_FILE" "$HERDR_CONFIG_FILE.bak"
      fi

      if [ -f "$HERDR_LIVE_CONFIG" ]; then
        run ln -sf "$HERDR_LIVE_CONFIG" "$HERDR_CONFIG_FILE"
      fi
    '';

    # Register herdr's session/agent-state integrations with GitHub
    # Copilot CLI and OpenCode. Both `herdr integration install <name>`
    # calls are documented as idempotent (safe to re-run on every
    # rebuild) and require the target tool's config directory to already
    # exist first.
    #
    # herdr's OpenCode integration supports both OpenCode v1 (tui.jsonc)
    # and OpenCode v2 (cli.json) from a single `herdr integration
    # install opencode` call — unlike rtk's opencode plugin
    # (nix/modules/home/rtk.nix), this does not need to be gated on
    # lcars.opencode2.enable.
    #
    # NOTE: if OpenCode still has legacy v1 TUI preferences pending
    # migration (tui.json/kv.json) when this first runs, herdr defers v2
    # registration until after OpenCode's own migration runs once. In
    # that case, start opencode2 once, then re-run `herdr integration
    # install opencode` manually (or trigger this activation again via a
    # rebuild).
    #
    # Uses the absolute Homebrew path directly rather than `command -v
    # herdr`, because home-manager's activation script runs with its own
    # hardcoded minimal PATH that does not include `/opt/homebrew/bin` —
    # a PATH-based lookup silently no-ops instead of erroring, hiding the
    # failure (same PATH gotcha as nix/modules/home/rtk.nix).
    herdrInitCopilot = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      if [ -x /opt/homebrew/bin/herdr ] && [ -d "$HOME/.copilot" ]; then
        run /opt/homebrew/bin/herdr integration install copilot
      fi
    '';

    herdrInitOpencode = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      if [ -x /opt/homebrew/bin/herdr ] && [ -d "$HOME/.config/opencode" ]; then
        run /opt/homebrew/bin/herdr integration install opencode
      fi
    '';
  };
}
