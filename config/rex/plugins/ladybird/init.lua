-- Ladybird (headless terminal mode) as a Rex block, with a React Grab style
-- pointer: point at anything on the page, add a comment, and it is typed into
-- the agent pane that opened the browser.
--
-- Based on https://x.com/islazp/status/2125838972094165382 (reviewed). The
-- pane now runs ladybird-pointer.mjs, which starts Ladybird and a local
-- bridge. The bridge puts an address bar (back, forward, reload, address,
-- zoom, close) at the top of every page, and a pointer that sends what you
-- select and comment on to the agent pane. No telemetry: the bundled
-- react-grab has its version check and web font import removed.
local HOME = os.getenv("HOME") or ""
local CONFIG = os.getenv("XDG_CONFIG_HOME") or (HOME .. "/.config")
local DIR = CONFIG .. "/rex/plugins/ladybird"
local NODE = "/opt/homebrew/bin/node"
local POINTER = DIR .. "/ladybird-pointer.mjs"
local HOME_URL = "https://ladybird.org"

-- `agent_pane` is where picks are typed: the pane the action ran from.
local function ladybird_block(url, agent_pane)
  local command = { NODE, POINTER, "run" }
  if agent_pane ~= nil then
    table.insert(command, "--agent-pane")
    table.insert(command, agent_pane)
  end
  table.insert(command, "--")
  table.insert(command, url or HOME_URL)
  return rex.layout.block{
    flavor  = "com.superlogical.terminal.shell",
    options = {
      shell   = "none", -- run the bridge directly; the pane closes when you Ctrl-Q
      command = command,
    },
  }
end

rex.action{
  name     = "ladybird_split",
  title    = "Ladybird: Open in Split",
  keywords = "browser web ladybird pointer grab",
  args     = { url = "string?" },
  run      = function(ctx, args)
    local r, err = rex.session.new_split{
      anchor_id = ctx.block_id,
      direction = "horizontal",
      side      = "after",
      focus     = true,
      layout    = ladybird_block(args.url, ctx.block_id),
    }
    if err ~= nil then error(err, 0) end
    return r
  end,
}

rex.action{
  name     = "ladybird_float",
  title    = "Ladybird: Open Floating",
  keywords = "browser web ladybird pointer grab",
  args     = { url = "string?" },
  run      = function(ctx, args)
    local r, err = rex.session.new_layer{
      bounds = { 0.05, 0.05, 0.9, 0.9 },
      focus  = true,
      layout = ladybird_block(args.url, ctx.block_id),
    }
    if err ~= nil then error(err, 0) end
    return r
  end,
}

-- Page commands go to the Ladybird pane this runs from, or to every Ladybird
-- pane when it runs from somewhere else (the agent's pane, say).
local function send(block, command, ...)
  local argv = { NODE, POINTER, "send", command }
  if block ~= nil then
    table.insert(argv, "--block")
    table.insert(argv, block)
  end
  local text = { ... }
  if #text > 0 then
    table.insert(argv, "--")
    for _, word in ipairs(text) do table.insert(argv, word) end
  end
  local r, err = rex.exec(argv)
  if r == nil then error(err, 0) end
  return r
end

local function page_command(command)
  return function(ctx)
    local r = send(ctx.block_id, command)
    if not r.ok then r = send(nil, command) end
    if not r.ok then error("Ladybird: no Ladybird pane is open", 0) end
    return {}
  end
end

local function page_action(name, title, keywords, command)
  rex.action{
    name     = name,
    title    = title,
    keywords = "ladybird " .. keywords,
    run      = page_command(command),
  }
end

-- The pointer is React Grab; the page's own toolbar toggles it too.
page_action("ladybird_pointer", "Ladybird: Toggle Pointer", "pointer grab select element comment react", "toggle")
page_action("ladybird_zoom_in", "Ladybird: Zoom In", "zoom bigger larger", "zoom-in")
page_action("ladybird_zoom_out", "Ladybird: Zoom Out", "zoom smaller", "zoom-out")
page_action("ladybird_zoom_reset", "Ladybird: Reset Zoom", "zoom 100 actual size", "zoom-reset")
page_action("ladybird_bar", "Ladybird: Collapse or Expand Address Bar", "toolbar navbar minimal hide show", "bar")
page_action("ladybird_bar_position", "Ladybird: Move Address Bar to Top or Bottom", "toolbar navbar position", "bar-position")

-- Asks for an address in Rex's own prompt, and sends it to the Ladybird pane.
-- The toolbar's address field runs this (the bridge calls `rex do
-- ladybird_address block=<pane>`), and so does cmd+alt+l.
rex.action{
  name     = "ladybird_address",
  title    = "Ladybird: Go to Address…",
  keywords = "ladybird url address location navigate",
  args     = { block = "string?" },
  run      = function(ctx, args)
    local target = args.block or ctx.block_id
    local r = send(target, "url")
    if not r.ok then
      target = nil -- not run from a Ladybird pane: use the open one
      r = send(nil, "url")
    end
    if not r.ok then error("Ladybird: no Ladybird pane is open", 0) end
    local current = (r.stdout or ""):match("^[^\r\n]*") or ""
    local address = rex.ui.input{
      title       = "Go to",
      placeholder = "URL, localhost:3000 or search words",
      value       = current,
      confirm     = "Go",
    }
    if address == nil or address:match("^%s*$") then return {} end
    r = send(target, "navigate", address)
    if not r.ok then error("Ladybird: couldn't reach the pane: " .. (r.stderr or ""), 0) end
    return {}
  end,
}

-- Selecting an element doesn't send it to the agent. The bridge holds the
-- selection (React Grab's reference) and runs this (`rex do ladybird_describe
-- block=<pane> pick=<id>`): Rex asks "Describe your change" with an empty field,
-- and on enter the bridge sends the held reference and what you typed to the
-- agent together. Escape drops the selection.
rex.action{
  name     = "ladybird_describe",
  title    = "Ladybird: Describe Selection…",
  keywords = "ladybird pointer grab selection comment describe change",
  args     = { block = "string?", pick = "string?" },
  run      = function(ctx, args)
    local target = args.block or ctx.block_id
    if args.pick == nil then
      error("Ladybird: nothing is selected. Turn the pointer on and click an element first.", 0)
    end
    local comment = rex.ui.input{
      title       = "Describe your change",
      placeholder = "What should change?",
      confirm     = "Send to agent",
    }
    if comment == nil then
      send(target, "discard", args.pick)
      return {}
    end
    local r = send(target, "comment", args.pick, comment)
    if not r.ok then error("Ladybird: couldn't send the comment: " .. (r.stderr or ""), 0) end
    return {}
  end,
}

rex.bind("cmd+shift+b", "ladybird_split")
rex.bind("cmd+alt+b", "ladybird_float")
rex.bind("cmd+shift+g", "ladybird_pointer")
rex.bind("cmd+alt+l", "ladybird_address")
