# Rex (https://www.superlogical.com/rex): the app is installed by hand; this
# module only delivers its Lua config. See nix/options/rex.nix.
{
  config,
  files,
  lib,
  lcars,
  ...
}:
let
  rexDir = "${config.home.homeDirectory}/.config/rex";
in
lib.mkIf lcars.rex.enable {
  # ~/.config/rex/init.lua defines `ask_user`, the action agents call with
  #   rex do ask_user --args '{"title": "...", "items": [...]}'
  # to put a question to the person in the Rex app. Prompts need a Rex app
  # and server new enough for `rex.ui` (app build 2063 / server API 19 or
  # newer). After a deploy run `rex config reload`.
  #
  # It is NOT linked with xdg.configFile: `leaf rex install` (leaf is
  # https://leaf.dipxsy.app, installed via Homebrew, see leaf.nix) writes
  # ~/.config/rex/plugins/leaf/init.lua and appends its own managed block to
  # init.lua, which fails on a read-only store symlink. So on every activation
  # init.lua is rewritten as a writable copy of config/rex/init.lua and leaf
  # then adds the block and plugin itself; both always come from their source.
  home.activation.installRexInit =
    lib.hm.dag.entryAfter [ "linkGeneration" "fixLeafDataOwnership" ]
      ''
        rex_dir=${lib.escapeShellArg rexDir}
        leaf_bin=/opt/homebrew/bin/leaf
        run mkdir -p "$rex_dir"
        # Drop the old store symlink and a plugin dir left root-owned by a sudo run of leaf.
        if [ -L "$rex_dir/init.lua" ]; then run rm "$rex_dir/init.lua"; fi
        if [ -d "$rex_dir/plugins/leaf" ] && [ ! -O "$rex_dir/plugins/leaf" ]; then
          run mv "$rex_dir/plugins/leaf" "$rex_dir/plugins/leaf.root-owned.$(date +%Y%m%d%H%M%S)"
        fi
        run install -m 644 ${files}/rex/init.lua "$rex_dir/init.lua"
        if [ -x "$leaf_bin" ]; then
          run "$leaf_bin" rex install
        else
          warnEcho "leaf not found at $leaf_bin; run 'leaf rex install' after installing it"
        fi
      '';

  # Ladybird (/Applications/Ladybird.app, installed by hand) as a Rex pane via
  # its headless terminal mode, plus a floating address bar with zoom and a React Grab
  # style pointer that types what you select and comment on into the agent
  # pane. The whole directory is linked: init.lua, the node bridge, the page
  # scripts and the vendored react-grab bundle. cmd+shift+b splits, cmd+alt+b
  # floats, cmd+shift+g toggles the pointer, cmd+alt+l asks for an address.
  # Loaded from init.lua by absolute path, like the leaf plugin.
  xdg.configFile."rex/plugins/ladybird".source = "${files}/rex/plugins/ladybird";
}
