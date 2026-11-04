{ lib, ... }:
{
  options.lcars.omp.enable = lib.mkOption {
    type = lib.types.bool;
    default = false;
    description = "Install omp (Oh My Pi, https://omp.sh), a coding agent, via the Homebrew tap can1357/tap.";
  };
}
