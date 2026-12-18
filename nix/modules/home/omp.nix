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

  # leaf also finds the pane an agent runs in by the name the program was
  # started with (argv0), not the binary behind it. Started as `omp`, the pane
  # is invisible to leaf: "ask agent" from its browser/reader/diff goes to the
  # clipboard instead of the pane. Starting it through the `pi` link above
  # makes leaf see it. A fish function (not an alias) so `omp` keeps working
  # for every interactive launch.
  programs.fish.functions.omp = lib.mkIf lcars.rex.enable {
    description = "omp, started as `pi` so leaf can find its pane";
    body = "command pi $argv";
  };

  # Speaks (macOS `say`) when an agent finishes or needs attention. Source:
  # config/omp/extensions/voice-notify.ts. Gated by lcars.omp.voiceNotify.enable.
  home.file.".omp/agent/extensions/voice-notify.ts" = lib.mkIf lcars.omp.voiceNotify.enable {
    source = ../../../config/omp/extensions/voice-notify.ts;
  };
}
