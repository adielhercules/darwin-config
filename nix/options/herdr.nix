{ lib, ... }:
{
  options.lcars.herdr.enable = lib.mkOption {
    type = lib.types.bool;
    default = false;
    description = "Enable herdr (https://herdr.dev), a terminal session/agent-state manager, and register its Copilot and OpenCode integrations.";
  };
}
