-- What the game publishes for the developer menu (dev_menu.*, packs/ui/contract/dev_menu.yaml) and
-- what the menu asks it to do: a console line of the few it runs. dev_facts.said is what came of
-- the last one, dev_facts.last how to do it again.

dev_facts = { said = "", failed = false, last = nil, asked = nil }

function dev_facts.number(name)
  local value = ui.setting("dev_menu." .. name)
  return type(value) == "number" and math.floor(value) or 0
end

function dev_facts.text(name)
  local value = ui.setting("dev_menu." .. name)
  return type(value) == "string" and value or ""
end

function dev_facts.on(name)
  return ui.setting("dev_menu." .. name) == true
end

function dev_facts.at_title()
  return ui.setting("dev_menu.game") == false
end

-- 12345 as 12 345.
function dev_facts.grouped(number)
  local digits = tostring(math.floor(number))
  local head = #digits % 3
  local parts = head > 0 and { string.sub(digits, 1, head) } or {}
  for at = head + 1, #digits, 3 do
    parts[#parts + 1] = string.sub(digits, at, at + 2)
  end
  return table.concat(parts, " ")
end

function dev_facts.time()
  return string.format("%d:%02d", dev_facts.number("hour"), dev_facts.number("minute"))
end

-- Squeezes a span to its box: `box` and `fit` (left, middle or right) are attributes of the span.
function dev_facts.fit(document, id)
  local span = document:get(id)
  local side = span:attribute("fit")
  local box = document:get(span:attribute("box") or id)
  local origins = { middle = "50% 50%", right = "100% 50%" }
  fit_text.fit(span, nil, function()
    local _, _, width = box:rect()
    return width - (side == "middle" and 20 or 0)
  end, origins[side])
end

function dev_facts.write(document, id, text)
  local span = document:get(id)
  if span:text() ~= text then
    span:set_text(text)
    dev_facts.fit(document, id)
  end
end

function dev_facts.refuse(text)
  dev_facts.said, dev_facts.failed = text, true
  dev_facts.asked = nil
end

-- Runs console lines. `what` says what they did: a text, or a function that reads it from the
-- game's values once the game answers (nil when it did not do it). `again` is what the quick page
-- repeats: its name and what it does (these lines and `what` when nil).
function dev_facts.run(lines, what, again)
  for _, line in ipairs(lines) do
    ui.send(commands.DevMenuRun, line)
  end
  dev_facts.asked = { what = what, lines = lines, again = again }
end

-- The game ran the lines and its values are the ones they left (dev_menu.answer).
function dev_facts.answered()
  local asked = dev_facts.asked
  if asked == nil then
    return
  end
  dev_facts.asked = nil
  local what = asked.what
  if type(what) == "function" then
    what = what()
  end
  if what == nil then
    dev_facts.said, dev_facts.failed = t("dev_menu.not_done"), true
    return
  end
  dev_facts.said, dev_facts.failed = t("dev_menu.done", { what = what }), false
  dev_facts.last = asked.again
    or {
      name = what,
      go = function()
        dev_facts.run(asked.lines, asked.what)
      end,
    }
end

-- A species' icon of the evolution chart, or its first letter when the chart has none.
local chart = {}
local charted = -1

local function chart_icon(name)
  local count = ui.setting("player.chart.count") or 0
  if count ~= charted then
    charted, chart = count, {}
    for index = 0, count - 1 do
      local base = "player.chart." .. index .. "."
      local id = ui.setting(base .. "id") or ""
      chart[id] = base
      chart[t("species.digimon_names." .. id)] = base
    end
  end
  return chart[name]
end

function dev_facts.face(document, image_id, letter_id, id, name)
  local base = chart_icon(id) or chart_icon(name)
  local image = document:get(image_id)
  image:set_class("hidden", base == nil)
  document:get(letter_id):set_class("hidden", base ~= nil)
  if base ~= nil then
    local u, v = ui.setting(base .. "u") or 0, ui.setting(base .. "v") or 0
    image:set_attribute("src", "/" .. ui.setting(base .. "source"))
    image:set_attribute("rect", string.format("%d %d 16 16", u, v))
  else
    document:get(letter_id):set_text(string.match(name, utf8.charpattern) or "")
  end
end
