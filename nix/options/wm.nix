{ lib, ... }:
{
  options.lcars.wm.active = lib.mkOption {
    type = lib.types.enum [
      "yabai"
      "aerospace"
      "spaceman"
      "none"
    ];
    default = "yabai";
    description = "Which tiling window manager is active (\"none\" disables all managed ones). Only one of yabai/AeroSpace is ever enabled at a time (see openspec/changes/add-yabai-sketchybar/design.md, Decision 7). \"spaceman\" (https://anoma.ly/spaceman/) is an externally installed app: selecting it disables yabai and AeroSpace and exposes its Tinycast group, but Nix does not install or configure it.";
  };
}
