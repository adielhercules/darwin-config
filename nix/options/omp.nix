{ lib, ... }:
{
  options.lcars.omp.enable = lib.mkOption {
    type = lib.types.bool;
    default = false;
    description = "Install omp (Oh My Pi, https://omp.sh), a coding agent, via the Homebrew tap can1357/tap.";
  };

  options.lcars.omp.voiceNotify.enable = lib.mkOption {
    type = lib.types.bool;
    default = false;
    description = "Deploy the omp voice-notify extension (macOS `say` announces when an agent is done or needs attention) to ~/.omp/agent/extensions.";
  };
}
