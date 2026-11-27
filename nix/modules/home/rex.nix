# Rex (https://www.superlogical.com/rex): the app is installed by hand; this
# module only delivers its Lua config. See nix/options/rex.nix.
{
  files,
  lib,
  lcars,
  ...
}:
lib.mkIf lcars.rex.enable {
  # ~/.config/rex/init.lua defines `ask_user`, the action agents call with
  #   rex do ask_user --args '{"title": "...", "items": [...]}'
  # to put a question to the person in the Rex app. Prompts need a Rex app
  # and server new enough for `rex.ui` (app build 2063 / server API 19 or
  # newer). After a deploy run `rex config reload`.
  xdg.configFile."rex/init.lua".source = "${files}/rex/init.lua";
}
