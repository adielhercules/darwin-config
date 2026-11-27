{ pkgs, ... }:
{
  lcars = {
    shell.fish = {
      enable = true;
      pkg = pkgs.fish; # Omit or override if needed
    };
    # "yabai" | "aerospace" | "spaceman" | "none". Spaceman is installed by
    # hand (Nix manages no WM for it); yabai and AeroSpace are disabled.
    wm.active = "spaceman";
    # Status-bar feature flags. `height` is the single source of truth shared
    # between sketchybar's drawn bar (nix/modules/home/sketchybar/
    # sketchybarrc.sh, via the BAR_HEIGHT env var) and yabai's top-of-screen
    # `external_bar` reservation (nix/modules/darwin/yabai/default.nix) —
    # changing it here updates both.
    bar = {
      sketchybar.enable = false; # false restores the native macOS menu bar
      height = 28;
    };
    # OpenCode v2, installed via the Homebrew tap anomalyco/tap/opencode-v2
    # instead of v1's `opencode` formula (the two share a binary name and
    # are mutually exclusive). See nix/options/opencode.nix.
    opencode2.enable = true;
    # herdr terminal session/agent-state manager + Copilot/OpenCode
    # integrations. See nix/options/herdr.nix and nix/modules/home/herdr.nix.
    herdr.enable = true;
    # omp (Oh My Pi) coding agent via Homebrew. See nix/options/omp.nix and
    # nix/modules/home/omp.nix.
    omp.enable = true;
    # Rex init.lua with the `ask_user` action (agents ask questions in the Rex
    # app). See nix/options/rex.nix and nix/modules/home/rex.nix. Also gates
    # the leaf install (Homebrew, nix/darwin/profiles/defaults.nix).
    rex.enable = true;
  };
}
