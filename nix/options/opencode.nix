{ lib, ... }:
{
  options.lcars.opencode2.enable = lib.mkOption {
    type = lib.types.bool;
    default = true;
    description = "Whether to install OpenCode v2 via the Homebrew tap anomalyco/tap/opencode-v2 instead of the v1 `opencode` Homebrew formula. The two share the same binary name and conflict, so only one can be installed at a time.";
  };
}
