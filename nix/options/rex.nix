{ lib, ... }:
{
  options.lcars.rex.enable = lib.mkOption {
    type = lib.types.bool;
    default = false;
    description = "Deploy Rex's init.lua (~/.config/rex/init.lua), which defines the `ask_user` action agents use to ask questions in the Rex app (https://www.superlogical.com/rex/docs/customize/custom-ui). The Rex app itself is installed by hand.";
  };
}
