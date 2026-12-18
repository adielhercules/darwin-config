-- ask_user: lets an agent put a question to the person in the Rex app.
--   rex do ask_user --args '{"title":"Which env?","items":["dev","prod"],"allow_other":true}'
-- With `items` it shows a list (single or, with "multiple", multi-select); without it, a text field.
-- Result (JSON): {"answer":"dev"} | {"answers":["a","b"]} | {"text":"typed"} | {"cancelled":"<reason>"}
rex.action{
  name  = "ask_user",
  title = "Ask User (agent question)",
  args  = {
    title       = "string",
    items       = "array?",
    multiple    = "boolean?",
    allow_other = "boolean?",
    placeholder = "string?",
    value       = "string?",
    confirm     = "string?",
    timeout     = "number?",
  },
  run = function(ctx, args)
    local spec = {
      title       = args.title,
      placeholder = args.placeholder,
      value       = args.value,
      confirm     = args.confirm,
      timeout     = args.timeout,
    }
    local answer, why, detail
    if args.items ~= nil then
      spec.items       = args.items
      spec.multiple    = args.multiple
      spec.allow_other = args.allow_other
      answer, why, detail = rex.ui.pick(spec)
    else
      answer, why, detail = rex.ui.input(spec)
    end
    if answer == nil then return { cancelled = why, detail = detail } end
    if type(answer) == "table" then
      if answer.text ~= nil then return { text = answer.text } end
      return { answers = answer }
    end
    if args.items ~= nil then return { answer = answer } end
    return { text = answer }
  end,
}

-- Ladybird: headless terminal browser pane (cmd+shift+b split, cmd+alt+b floating)
dofile(os.getenv("HOME") .. "/.config/rex/plugins/ladybird/init.lua")

-- Program Resume: omp reports `/opt/homebrew/bin/omp --restore <session.jsonl>`
-- to its terminal; without a trust rule Rex logs `no_rule` and never resumes
-- it after a server restart. The bare name alone does not match the reported
-- full path. Sessions live under ~/.omp/agent/sessions.
rex.set("resume.trust.omp", {
  command = {
    { "omp", "/opt/homebrew/bin/omp" },
    "--restore",
    rex.match.under(os.getenv("HOME") .. "/.omp/agent/sessions"),
  },
})
