# Leader-key menu tree consumed by the Tinycast "Leader Key" extension
# (see ./extension/leader.js). Returned as a plain list of nodes; ./default.nix
# serialises it to ~/.config/tinycast-leader/config.json.
#
# Node shapes (the extension discriminates on which field is present):
#   { key; label; children = [ node ... ]; }   group (descend on key press)
#   { key; label; open = "<app path|name>"; }  `open -a <open>`
#   { key; label; shell = "<command>"; }       `/bin/zsh -c <command>`
#   { key; label; url = "<url>"; }             `open -g <url>` (tinycast:// deeplinks)
#
# `wm` (lcars.wm.active) selects which window-manager group is emitted, and
# `profile` (personal/work) selects the profile-only entries — the same two
# axes the former Tuna config merge used.
{
  lib,
  home,
  user,
  wm,
  profile,
}:
let
  g = key: label: children: { inherit key label children; };
  app = key: label: open: { inherit key label open; };
  sh = key: label: shell: { inherit key label shell; };
  link = key: label: url: { inherit key label url; };
  win =
    key: label: slug:
    link key label "tinycast://window-command/${slug}";

  isWork = profile == "work";

  # left/right/down/up, with the vocabulary each tool uses for the direction.
  dirs = [
    {
      key = "l";
      name = "Left";
      aero = "left";
      yabai = "west";
      display = "prev";
    }
    {
      key = "r";
      name = "Right";
      aero = "right";
      yabai = "east";
      display = "next";
    }
    {
      key = "d";
      name = "Down";
      aero = "down";
      yabai = "south";
      display = "next";
    }
    {
      key = "u";
      name = "Up";
      aero = "up";
      yabai = "north";
      display = "prev";
    }
  ];
  eachDir = f: map (d: sh d.key d.name (f d)) dirs;

  # ---- Shared top-level groups -------------------------------------------

  commands = g "c" "Commands" [
    (link "l" "Lock" "tinycast://system-action/lock-screen")
  ];

  open = g "o" " Open" (
    [
      (app "g" "ghostty" "/Applications/Ghostty.app")
      (app "r" "rex" "/Applications/Rex.app")
      (app "T" "tern" "/Applications/Tern.app")
      (app "m" "music" "Music")
      (app "f" "figma" "/Applications/Figma.app")
      (app "s" "safari" "Safari")
      (app "z" "zed" "/Applications/Zed.app")
      (app "n" "obsidian" "/Applications/Obsidian.app")
      (app "a" "android studio" "${home}/Applications/Android Studio.app")
      (app "x" "xcode" "/Applications/Xcode.app")
    ]
    ++ (
      if isWork then
        [
          (app "t" "teams" "/Applications/Microsoft Teams.app")
          (app "o" "outlook" "/Applications/Microsoft Outlook.app")
          (app "d" "dia" "/Applications/Dia.app")
          (app "c" "code" "/Applications/Visual Studio Code.app")
          (app "e" "edge" "/Applications/Microsoft Edge.app")
        ]
      else
        [ (app "d" "dia" "/Applications/Dia.app") ]
    )
  );

  windowGroup = g "w" "Window" [
    (win "a" "Comfortable" "almost-maximize")
    (g "t" "Thirds" [
      (g "e" "Two thirds" [
        (win "h" "First two thirds" "first-two-thirds")
        (win "l" "Last two thirds" "last-two-thirds")
      ])
      (win "c" "Center third" "center-third")
      (win "h" "First third" "first-third")
      (win "l" "Last third" "last-third")
    ])
    (win "c" "Center" "center")
    (win "f" "Full screen" "maximize")
    (win "h" "Left" "left-half")
    (win "H" "Max height" "maximize-height")
    (win "l" "Right" "right-half")
    (win "n" "First third" "first-third")
    (win "o" "Last two thirds" "last-two-thirds")
    (win "s" "Slide right" "move-right")
  ];

  # ---- AeroSpace -----------------------------------------------------------

  aero = cmd: "/etc/profiles/per-user/${user}/bin/aerospace ${cmd}";

  # `send` is the key that moves the window without following it; `key`
  # moves it and follows.
  aeroWorkspaces = [
    {
      key = "c";
      send = "C";
      name = "Communications";
      id = "C";
    }
    {
      key = "b";
      send = "B";
      name = "Browsing";
      id = "B";
    }
    {
      key = "t";
      send = "T";
      name = "Terminals";
      id = "T";
    }
    {
      key = "i";
      send = "I";
      name = "IDEs";
      id = "I";
    }
    {
      key = "d";
      send = "D";
      name = "Dev / Simulators";
      id = "D";
    }
    {
      key = "m";
      send = "M";
      name = "Music";
      id = "M";
    }
    {
      key = "1";
      send = "!";
      name = "misc";
      id = "1";
    }
  ]
  ++ lib.optional isWork {
    key = "k";
    send = "K";
    name = "Focus (work)";
    id = "F";
  };

  aerospace = g "a" "Aerospace" (
    map (w: sh w.key w.name (aero "workspace ${w.id}")) aeroWorkspaces
    ++ [
      (g "e" "Focus window" (
        eachDir (d: aero "focus ${d.aero}")
        ++ [ (sh "`" "Focus last window" (aero "focus-back-and-forth")) ]
      ))
      (sh "`" "Focus last workspace" (aero "workspace-back-and-forth"))
      (sh "f" "Fullscreen" (aero "fullscreen"))
      (sh "F" "Flatten workspace tree" (aero "flatten-workspace-tree"))
      (g "g" "Screens" [
        (g "f" "Focus screen" (eachDir (d: aero "focus-monitor ${d.aero}")))
        (g "w" "Move window" (eachDir (d: aero "move-node-to-monitor --focus-follows-window ${d.aero}")))
        (g "s" "Move workspace" (eachDir (d: aero "move-workspace-to-monitor ${d.aero}")))
      ])
      (g "j" "Join with" (eachDir (d: aero "join-with ${d.aero}")))
      (g "l" "Layout" [
        (sh "a" "Accordion" (aero "layout accordion horizontal vertical"))
        (sh "f" "Floating" (aero "layout floating tiling"))
        (sh "t" "Tiles" (aero "layout tiles vertical horizontal"))
      ])
      (g "s" "Send window to" [
        (g "d" "Directions" (eachDir (d: aero "move ${d.aero}")))
        (g "w" "Workspaces" (
          lib.concatMap (w: [
            (sh w.send w.name (aero "move-node-to-workspace ${w.id}"))
            (sh w.key w.name (aero "move-node-to-workspace ${w.id} --focus-follows-window"))
          ]) aeroWorkspaces
        ))
      ])
      (sh "R" "Reload config" (aero "reload-config"))
      (sh "r" "Mode resize" (aero "mode resize"))
      (win "z" "Center" "center")
    ]
  );

  # ---- Yabai ---------------------------------------------------------------

  yb = cmd: "/run/current-system/sw/bin/yabai -m ${cmd}";

  yabaiSpaces = [
    {
      key = "c";
      send = "C";
      name = "Communications";
      space = "desk1";
    }
    {
      key = "b";
      send = "B";
      name = "Browsing";
      space = "desk6";
    }
    {
      key = "t";
      send = "T";
      name = "Terminals";
      space = "desk4";
    }
    {
      key = "i";
      send = "I";
      name = "IDE";
      space = "desk2";
    }
    {
      key = "d";
      send = "D";
      name = "Dev / Simulators";
      space = "desk3";
    }
    {
      key = "m";
      send = "M";
      name = "Music";
      space = "desk5";
    }
    {
      key = "1";
      send = "!";
      name = "misc";
      space = "8";
    }
  ];

  # Yabai names the display moves by prev/next rather than a direction.
  displayDirs = [
    {
      key = "l";
      name = "Left (prev)";
      to = "prev";
    }
    {
      key = "r";
      name = "Right (next)";
      to = "next";
    }
    {
      key = "d";
      name = "Down (next)";
      to = "next";
    }
    {
      key = "u";
      name = "Up (prev)";
      to = "prev";
    }
  ];
  eachDisplayDir = f: map (d: sh d.key d.name (f d.to)) displayDirs;

  yabai = g "y" "Yabai" (
    map (s: sh s.key s.name (yb "space --focus ${s.space}")) yabaiSpaces
    ++ [
      (g "e" "Focus window" (
        eachDir (d: yb "window --focus ${d.yabai}")
        ++ [
          (sh "`" "Focus last window" (yb "window --focus recent"))
          (sh "n" "Stack next" (yb "window --focus stack.next"))
          (sh "p" "Stack prev" (yb "window --focus stack.prev"))
        ]
      ))
      (sh "`" "Focus last workspace" (yb "space --focus recent"))
      (sh "f" "Fullscreen" (yb "window --toggle zoom-fullscreen"))
      (sh "F" "Flatten workspace tree (reset stack layout)" (yb "space --layout stack"))
      (g "g" "Screens" [
        (g "f" "Focus screen" (eachDisplayDir (to: yb "display --focus ${to}")))
        (g "w" "Move window" (eachDisplayDir (to: yb "window --display ${to} --focus")))
        (g "s" "Move workspace" (eachDisplayDir (to: yb "space --display ${to}")))
      ])
      (g "j" "Join with" (eachDir (d: yb "window --warp ${d.yabai}")))
      (g "l" "Layout" [
        (sh "a" "Accordion (stack)" (yb "space --layout stack"))
        (sh "f" "Floating (window)" (yb "window --toggle float"))
        (sh "t" "Tiles (bsp)" (yb "space --layout bsp"))
        (sh "o" "Floating (space)" (yb "space --layout float"))
        (g "r" "Rotate" [
          (sh "1" "90°" (yb "space --rotate 90"))
          (sh "2" "180°" (yb "space --rotate 180"))
          (sh "3" "270°" (yb "space --rotate 270"))
        ])
        (g "m" "Mirror" [
          (sh "x" "X-axis" (yb "space --mirror x-axis"))
          (sh "y" "Y-axis" (yb "space --mirror y-axis"))
        ])
        (sh "b" "Balance sizes" (yb "space --balance"))
        (sh "e" "Equalize sizes" (yb "space --equalize"))
        (sh "s" "Toggle split" (yb "window --toggle split"))
      ])
      (g "s" "Send window to" [
        (g "d" "Directions" (eachDir (d: yb "window --swap ${d.yabai}")))
        (g "w" "Workspaces" (
          lib.concatMap (s: [
            (sh s.send s.name (yb "window --space ${s.space}"))
            (sh s.key s.name "${yb "window --space ${s.space}"} && ${yb "space --focus ${s.space}"}")
          ]) yabaiSpaces
        ))
      ])
      (sh "R" "Reload config" "launchctl kickstart -k gui/$(id -u)/org.nixos.yabai")
      (g "r" "Resize" [
        (sh "r" "Grow right" (yb "window --resize right:50:0"))
        (sh "R" "Shrink right" (yb "window --resize right:-50:0"))
        (sh "l" "Grow left" (yb "window --resize left:-50:0"))
        (sh "L" "Shrink left" (yb "window --resize left:50:0"))
        (sh "u" "Grow up" (yb "window --resize top:0:-50"))
        (sh "U" "Shrink up" (yb "window --resize top:0:50"))
        (sh "d" "Grow down" (yb "window --resize bottom:0:50"))
        (sh "D" "Shrink down" (yb "window --resize bottom:0:-50"))
        (sh "+" "Ratio +" (yb "window --ratio rel:0.05"))
        (sh "-" "Ratio -" (yb "window --ratio rel:-0.05"))
      ])
      (win "z" "Center" "center")
      (g "x" "Stack" (
        map (d: sh d.key "Stack ${lib.toLower d.name}" (yb "window --stack ${d.yabai}")) dirs
      ))
      (sh "n" "Native fullscreen" (yb "window --toggle native-fullscreen"))
      (g "w" "Window toggles" [
        (sh "s" "Sticky" (yb "window --toggle sticky"))
        (sh "p" "PIP" (yb "window --toggle pip"))
        (sh "d" "Shadow" (yb "window --toggle shadow"))
        (sh "m" "Minimize" (yb "window --minimize"))
        (sh "M" "Deminimize" (yb "window --deminimize"))
        (g "o" "Opacity" [
          (sh "o" "Opaque" (yb "window --opacity 1.0"))
          (sh "t" "Transparent" (yb "window --opacity 0.85"))
        ])
        (sh "a" "Scratchpad assign" (yb "window --scratchpad term"))
        (sh "A" "Scratchpad recover" (yb "window --scratchpad recover"))
        (sh "r" "Raise" (yb "window --raise"))
        (sh "b" "Lower" (yb "window --lower"))
      ])
      (g "p" "Placement" [
        (sh "l" "Left half" (yb "window --grid 1:2:0:0:1:1"))
        (sh "r" "Right half" (yb "window --grid 1:2:1:0:1:1"))
        (sh "u" "Top half" (yb "window --grid 2:1:0:0:1:1"))
        (sh "d" "Bottom half" (yb "window --grid 2:1:0:1:1:1"))
        (sh "m" "Maximize" (yb "window --grid 1:1:0:0:1:1"))
      ])
      (g "N" "Space management" [
        (sh "c" "Create space" (yb "space --create"))
        (sh "d" "Destroy space" (yb "space --destroy"))
      ])
      (g "O" "Order spaces" [
        (sh "m" "Move prev" (yb "space --move prev"))
        (sh "M" "Move next" (yb "space --move next"))
        (sh "s" "Swap prev" (yb "space --swap prev"))
        (sh "S" "Swap next" (yb "space --swap next"))
        (sh "w" "Switch prev" (yb "space --switch prev"))
        (sh "W" "Switch next" (yb "space --switch next"))
      ])
    ]
  );

  # ---- Spaceman ------------------------------------------------------------
  # https://anoma.ly/spaceman/ — externally installed (/Applications), driven
  # through its bundled CLI over the agent's control socket.

  sm = cmd: "/Applications/Spaceman.app/Contents/MacOS/spaceman ctl ${cmd}";

  # Spaceman's numbered workspaces are 1-10 (Option+1..0); `send` (shifted
  # digit) moves the window without following it, `key` moves and follows.
  spacemanWorkspaces = [
    {
      key = "1";
      send = "!";
      id = "1";
    }
    {
      key = "2";
      send = "@";
      id = "2";
    }
    {
      key = "3";
      send = "#";
      id = "3";
    }
    {
      key = "4";
      send = "$";
      id = "4";
    }
    {
      key = "5";
      send = "%";
      id = "5";
    }
    {
      key = "6";
      send = "^";
      id = "6";
    }
    {
      key = "7";
      send = "&";
      id = "7";
    }
    {
      key = "8";
      send = "*";
      id = "8";
    }
    {
      key = "9";
      send = "(";
      id = "9";
    }
    {
      key = "0";
      send = ")";
      id = "10";
    }
  ];

  spaceman = g "m" "Spaceman" [
    (g "e" "Focus window" (
      eachDir (d: sm "focus ${d.aero}") ++ [ (sh "n" "Next tile" (sm "focus next")) ]
    ))
    (g "j" "Move tile" (eachDir (d: sm "move-direction ${d.aero}")))
    (g "t" "Send window to" (
      lib.concatMap (w: [
        (sh w.send "Workspace ${w.id}" (sm "move ${w.id}"))
        (sh w.key "Workspace ${w.id} (follow)" "${sm "move ${w.id}"} && ${sm "switch ${w.id}"}")
      ]) spacemanWorkspaces
    ))
    (sh "l" "Toggle root split axis" (sm "layout"))
    (sh "f" "Stacked layout (fullscreen, toggle)" (sm "fullscreen"))
    (sh "b" "Balance" (sm "balance"))
    (g "r" "Resize" [
      (sh "g" "Grow" (sm "resize grow"))
      (sh "s" "Shrink" (sm "resize shrink"))
    ])
    (sh "T" "Retile" (sm "retile"))
    (sh "p" "Pause tiling" (sm "pause"))
    (sh "P" "Resume tiling" (sm "resume"))
    (sh "R" "Restart" (sm "restart"))
    (win "z" "Center" "center")
  ];
in
[
  commands
  open
]
++ lib.optional (wm == "aerospace") aerospace
++ lib.optional (wm == "aerospace") (
  sh "'" "Last window or workspace"
    "${aero "focus-back-and-forth"} || ${aero "workspace-back-and-forth"}"
)
++ lib.optional (wm == "yabai") yabai
++ lib.optional (wm == "spaceman") spaceman
++ [
  (win "z" "Center Window" "center")
  windowGroup
  (link "n" "Windows" "tinycast://command/switch-windows")
  (g "s" "Spaces" (
    [
      (win "n" "Next" "next-space")
      (win "t" "Previous" "previous-space")
    ]
    # Spaceman workspaces: backtick toggles to the previous one, digit
    # switches, shifted digit sends the focused window there without
    # following (the follow variant lives under m/t).
    ++ lib.optionals (wm == "spaceman") (
      [ (sh "`" "Previous workspace" (sm "back-and-forth")) ]
      ++ lib.concatMap (w: [
        (sh w.key "Workspace ${w.id}" (sm "switch ${w.id}"))
        (sh w.send "Send to workspace ${w.id}" (sm "move ${w.id}"))
      ]) spacemanWorkspaces
    )
  ))
  (app "r" "Rex" "/Applications/Rex.app")
]
