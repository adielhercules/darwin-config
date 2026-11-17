{
  config,
  lib,
  profile,
  lcars,
  ...
}:

# Tinycast replaces Tuna. Tinycast has no nested leader-key mode, so the old
# Tuna combo menus live in a small local extension (./extension) that renders
# the tree from ./tree.nix as a type-to-descend List.
#
# Manual, one-time steps Nix cannot do (Tinycast keeps these in its own app
# state):
#   1. Settings -> Extensions: enable extensions, then Install -> Add from
#      folder -> ~/.config/tinycast-leader/extension
#   2. Settings -> Window Management: enable it (the `w`/`z`/`s` groups use
#      tinycast://window-command/* deeplinks). Choose "Always Allow" the first
#      time each deeplink prompts.
#   3. Record a global shortcut on the "Leader Key" extension command
#      (Tuna used Option+R for its combo mode) and one for Show Launcher.
#
# The tree is read at runtime, so a rebuild updates the menu without
# reinstalling the extension; the extension only needs re-adding when
# ./extension itself changes.
let
  tree = import ./tree.nix {
    inherit lib profile;
    home = config.home.homeDirectory;
    user = config.home.username;
    wm = lcars.wm.active;
  };
in
{
  home.file.".config/tinycast-leader/config.json".text = builtins.toJSON tree;
  home.file.".config/tinycast-leader/extension".source = ./extension;
}
