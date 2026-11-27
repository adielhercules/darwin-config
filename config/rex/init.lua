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
