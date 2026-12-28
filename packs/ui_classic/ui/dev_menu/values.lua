-- The partner's page (a row per stat and care value, set by its parts, a step or its maximum) and
-- the switches' page: the two developer switches, the options the options page does not list, and
-- the row that puts them back.

dev_values = {}

local Parts = 10
local Rows = 10

-- top: the value the whole bar stands for; best: what Enter sets.
local Values = {
  { id = "hp", label = "pause_menu.evoreq.stat.hp", top = 9999, step = 100, low = 1 },
  { id = "mp", label = "pause_menu.evoreq.stat.mp", top = 9999, step = 100, low = 1 },
  { id = "offense", label = "pause_menu.evoreq.stat.off", top = 999, step = 10, low = 1 },
  { id = "defense", label = "pause_menu.evoreq.stat.def", top = 999, step = 10, low = 1 },
  { id = "speed", label = "pause_menu.evoreq.stat.spd", top = 999, step = 10, low = 1 },
  { id = "brains", label = "pause_menu.evoreq.stat.brn", top = 999, step = 10, low = 1 },
  { id = "happiness", label = "partner_menu.happiness", top = 100, step = 10, low = 0 },
  { id = "discipline", label = "partner_menu.discipline", top = 100, step = 10, low = 0 },
  { id = "tiredness", label = "partner_menu.tiredness", top = 100, step = 10, low = 0, best = 0 },
  { id = "care", label = "partner_menu.care_mistakes", top = 20, step = 1, low = 0, best = 0 },
  { id = "lives", label = "dev_menu.lives", top = 3, step = 1, low = 1 },
  { id = "weight", label = "partner_menu.weight", top = 99, step = 1, low = 1 },
}
local by_id = {}
for _, value in ipairs(Values) do
  by_id[value.id] = value
end

local buttons = { "heal", "best", "care", "learn", "sleep", "toilet" }
local top = 0

local function line_of(id, number)
  return string.format('partner_set("%s %d")', id, number)
end

local function current(id)
  return dev_facts.number("partner." .. id)
end

function dev_values.partner_name()
  local name = dev_facts.text("partner.name")
  return name ~= "" and name or t("species.digimon_names." .. dev_facts.text("partner.species"))
end

function dev_values.partner_level()
  local level = dev_facts.number("partner.level")
  return level > 0 and t("pause_menu.chart_level." .. level) or ""
end

local function best_lines()
  local lines = {}
  for index = 1, 6 do
    lines[index] = line_of(Values[index].id, Values[index].top)
  end
  lines[#lines + 1] = 'heal("")'
  return lines
end

local Care = { happiness = 100, discipline = 100, tiredness = 0, care = 0 }

local function care_lines()
  local lines = {}
  for id, number in pairs(Care) do
    lines[#lines + 1] = line_of(id, number)
  end
  table.sort(lines)
  return lines
end

local Presses = {
  heal = { "dev_menu.heal", { 'heal("")' } },
  best = { "dev_menu.all_max", best_lines() },
  care = { "dev_menu.care_full", care_lines() },
  learn = { "dev_menu.learn", { 'learn_all("")' } },
  sleep = { "dev_menu.sleep", { 'sleep("")' } },
  toilet = { "dev_menu.toilet", { 'toilet("")' } },
}

-- True when `id` is one of the partner's buttons, nil when it is not.
function dev_values.press(_document, id)
  local press = Presses[id]
  if press == nil then
    return nil
  end
  dev_facts.run(press[2], t(press[1]))
  refresh_menu()
  return true
end

local function set_value(value, number)
  number = math.max(value.low, math.min(value.top, number))
  dev_facts.run({ line_of(value.id, number) }, function()
    return t(
      "dev_menu.option",
      { name = t(value.label), value = dev_facts.grouped(current(value.id)) }
    )
  end)
  refresh_menu()
end

-- A step goes to the next round number, so 1234 goes to 1300 or 1200.
function dev_values.step(_document, id, step)
  local value = by_id[id]
  local steps = current(id) / value.step
  local next = step > 0 and math.floor(steps) + 1 or math.ceil(steps) - 1
  set_value(value, next * value.step)
end

function dev_values.set_part(_document, id, part)
  local value = by_id[id]
  set_value(value, math.floor(value.top * part / Parts + 0.5))
end

local function refresh_partner(document)
  local name = dev_values.partner_name()
  dev_facts.write(document, "who-name-text", name)
  dev_facts.write(document, "who-about-text", dev_values.partner_level())
  dev_facts.face(document, "who-face", "who-letter", dev_facts.text("partner.species"), name)
  for _, value in ipairs(Values) do
    local number = current(value.id)
    dev_facts.write(document, value.id .. "-name", t(value.label))
    local shown = number < 0 and "-" .. dev_facts.grouped(-number) or dev_facts.grouped(number)
    dev_facts.write(document, value.id .. "-value", shown)
    local lit = math.floor(number / value.top * Parts + 0.5)
    for part = 1, Parts do
      document:get(value.id .. "-part-" .. part):set_class("on", part <= lit)
    end
  end
end

-- A label written for "name: value", without its colon (no byte class: it would eat into a letter).
local function bare(text)
  return (text:gsub("：%s*$", ""):gsub("[%s:]+$", ""))
end

-- The switches' page. The two switches are the game's own; the rest are game_options.developer.
local Switches = {
  { setting = "dev_tools", label = "dev_menu.dev_tools" },
  { setting = "free_exploration", label = "dev_menu.exploration" },
}

local function rows()
  local list = { Switches[1], Switches[2] }
  for _, option in ipairs(game_options.developer) do
    if option.shown() then
      list[#list + 1] = { option = option, label = option.label }
    end
  end
  list[#list + 1] = { reset = true, label = "pause_menu.options_reset" }
  return list
end

local function past()
  return math.max(0, #rows() - Rows)
end

local function row_text(row)
  if row.option ~= nil then
    return game_options.text(row.option)
  end
  if row.setting ~= nil then
    return t(ui.setting(row.setting) == true and "dev_menu.on" or "dev_menu.off")
  end
  return ""
end

local function is_on(row)
  if row.option ~= nil then
    return game_options.kind(row.option) == "toggle" and game_options.value(row.option) == true
  end
  return row.setting ~= nil and ui.setting(row.setting) == true
end

local function change_row(row, step, clamp)
  if row.reset then
    local shown = {}
    for _, other in ipairs(rows()) do
      shown[#shown + 1] = other.option
    end
    game_options.reset(shown)
    dev_facts.said = t("dev_menu.done", { what = t(row.label) })
  elseif row.option ~= nil then
    game_options.change(row.option, step, clamp)
  else
    ui.send(row.setting, ui.setting(row.setting) ~= true)
  end
end

local function refresh_settings(document)
  local list = rows()
  top = math.min(top, past())
  for slot = 1, Rows do
    local row = list[top + slot]
    local id = "option-" .. slot
    local element = document:get(id)
    element:set_class("hidden", row == nil)
    if row ~= nil then
      local toggle = row.option == nil or game_options.kind(row.option) == "toggle"
      element:set_class("toggle", toggle and not row.reset)
      element:set_class("reset", row.reset == true)
      element:set_class("on", is_on(row))
      dev_facts.write(document, id .. "-name", bare(t(row.label, { value = "" })))
      dev_facts.write(document, id .. "-value", row_text(row))
    end
  end
  local size = 100 * Rows / math.max(Rows, #list)
  document:get("options-rail"):set_class("still", past() == 0)
  local thumb = document:get("options-rail-thumb")
  thumb:set_property("height", string.format("%.1f%%", size))
  local place = past() > 0 and (100 - size) * top / past() or 0
  thumb:set_property("top", string.format("%.1f%%", place))
end

function dev_values.change(document, slot, step)
  dev_cursor.take(document, "option-" .. slot)
  change_row(rows()[top + slot], step, true)
  refresh_menu()
end

function dev_values.confirm(document, slot)
  dev_cursor.take(document, "option-" .. slot)
  change_row(rows()[top + slot], 1, false)
  refresh_menu()
end

function dev_values.turn(_document, step)
  local before = top
  top = math.max(0, math.min(past(), top + step))
  if top ~= before then
    refresh_menu()
  end
  return top ~= before
end

function dev_values.wheel(document, event)
  dev_values.turn(document, event.wheel > 0 and 1 or -1)
end

function dev_values.refresh(document, page)
  if page == "partner" then
    refresh_partner(document)
  else
    refresh_settings(document)
  end
end

function dev_values.ids(page)
  local ids = {}
  if page == "partner" then
    for index, value in ipairs(Values) do
      ids[index] = value.id
    end
    for _, id in ipairs(buttons) do
      ids[#ids + 1] = "partner-" .. id
    end
  else
    for slot = 1, math.min(Rows, #rows()) do
      ids[slot] = "option-" .. slot
    end
  end
  return ids
end

function dev_values.first(page)
  return page == "partner" and "hp" or "option-1"
end

-- Up and down scroll at the ends of what shows, and go round at the ends of the list.
local function settings_action(document, slot, action)
  if action == "left" or action == "right" then
    change_row(rows()[top + slot], action == "left" and -1 or 1, true)
    refresh_menu()
    return true
  elseif action == "confirm" then
    dev_values.confirm(document, slot)
    return true
  elseif action == "up" and slot == 1 then
    if not dev_values.turn(document, -1) then
      top = past()
      dev_cursor.take(document, "option-" .. #rows() - top)
      refresh_menu()
    end
    return true
  elseif action == "down" and top + slot == #rows() then
    top = 0
    dev_cursor.take(document, "option-1")
    refresh_menu()
    return true
  elseif action == "down" and slot == Rows then
    dev_values.turn(document, 1)
    return true
  end
  return false
end

function dev_values.action(document, id, action)
  local slot = tonumber(string.match(id, "^option%-(%d+)$"))
  if slot ~= nil then
    return settings_action(document, slot, action)
  end
  local value = by_id[id]
  if value == nil then
    return false
  end
  if action == "left" or action == "right" then
    dev_values.step(document, id, action == "left" and -1 or 1)
    return true
  elseif action == "confirm" then
    set_value(value, value.best or value.top)
    return true
  end
  return false
end
