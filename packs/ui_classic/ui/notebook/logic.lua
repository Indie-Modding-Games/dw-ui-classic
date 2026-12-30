-- The island notebook, a dwe improvement: goals with six entries each, and what the player knows
-- of them. It opens over the pause menu (ui.show("notebook", true)), or from the story when it is
-- handed over.

local Name = "notebook"
local Width, Height = 1920, 1080
local UnitsPerRem = 20
local Columns = 3
local Steps = { left = -1, right = 1, up = -Columns, down = Columns }
local Keys = {
  up = "move_up",
  left = "move_left",
  down = "move_down",
  right = "move_right",
  previous = "tab_previous",
  next = "tab_next",
}

-- `fresh` has the level the player last saw of each entry that changed since.
local view = { chosen = 0, design = "book", fresh = {} }
local fitted = nil

local function fit(document)
  local _, _, width, height = document:get("screen"):rect()
  if width <= 0 or height <= 0 then
    return
  end
  local cut_out = ui.setting("safe_area.right") or 0
  local key = string.format("%d %d %.1f", width, height, cut_out)
  if fitted == key then
    return
  end
  fitted = key
  local unit = math.min(width / Width, height / Height)
  detail.unit = unit
  document:set_property("font-size", string.format("%.3fdp", unit * UnitsPerRem))
  local page = document:get("page")
  page:set_property("left", string.format("%.2fdp", (width - Width * unit) / 2))
  page:set_property("top", string.format("%.2fdp", (height - Height * unit) / 2))
  page:set_class("unfit", false)
  document:get("close"):set_property("margin-right", string.format("%.1fpx", cut_out))
  -- The table goes on past the page.
  local cover = math.max(width / Width, height / Height)
  if view.design == "board" then
    cover = unit
  end
  local desk = document:get("desk")
  desk:set_property("width", string.format("%.2fdp", Width * cover))
  desk:set_property("height", string.format("%.2fdp", Height * cover))
  desk:set_property("left", string.format("%.2fdp", (width - Width * cover) / 2))
  desk:set_property("top", string.format("%.2fdp", (height - Height * cover) / 2))
end

local function read()
  notebook.read()
  view.fresh = {}
  for at, entry in ipairs(notebook.entries) do
    if entry.seen < entry.level then
      view.fresh[at] = entry.seen
    end
  end
end

local function entry_now()
  return notebook.entries[view.chosen + 1]
end

local function draw_goal(document)
  local rooms = designs.Rooms[view.design]
  local words, share, needs = notebook.progress()
  writing.put(document, "goal-title", notebook.title, rooms.title)
  writing.put(document, "progress", words, rooms.title)
  writing.put(document, "goal-name", notebook.title, 400)
  writing.put(document, "goal-count", words, 400)
  document:get("page"):set_class("needs", #needs > 0)
  for index = 1, notebook.Needs do
    local need, name = needs[index], "need-" .. (index - 1)
    document:get(name):set_class("shown", need ~= nil)
    document:get(name):set_class("met", need ~= nil and need.met)
    writing.put(document, "need-label-" .. (index - 1), need and need.label or "", rooms.need)
  end
  document:get("meter-fill"):set_property("width", string.format("%.1f%%", share * 98.6))
  local picture = notebook.picture ~= "" and notebook.picture or notebook.map
  entries.show(document:get("goal-picture"), picture, "cover")
  entries.show(document:get("chart-map"), notebook.map, "cover")
  for index = 0, 7 do
    local ribbon = document:get("ribbon-" .. index)
    ribbon:set_class("shown", notebook.goals > 1 and index < notebook.goals)
    ribbon:set_class("open", index == notebook.goal - 1)
    local icon = ui.setting("notebook.tab." .. (index + 1) .. ".icon") or ""
    icon = index < notebook.goals and icon ~= "" and icon .. "?downscale=smooth" or nil
    entries.show(document:get("ribbon-icon-" .. index), icon)
  end
  document
    :get("says-goal")
    :set_text(string.format("%s %d/%d", t("notebook.key_goal"), notebook.goal, notebook.goals))
end

local function draw_entry(document)
  local entry = entry_now()
  if entry == nil then
    return
  end
  detail.draw(document, entry, designs.Rooms[view.design])
  entries.choose(document, view.chosen)
end

-- What the player did not see yet of the chosen entry comes out once.
local function reveal(document, waits)
  local entry, before = entry_now(), view.fresh[view.chosen + 1]
  if entry == nil or before == nil then
    return
  end
  view.fresh[view.chosen + 1] = nil
  document:get("slot-" .. view.chosen):set_class("fresh", false)
  entries.reveal(document, view.design, view.chosen, entry, before)
  detail.reveal(document, entry, before, waits)
end

local function draw(document)
  view.design = designs.now()
  designs.apply(document, view.design)
  local touch = touch_input.active()
  local screen = document:get("screen")
  screen:set_class(touch_input.layout_class, touch)
  local page = document:get("page")
  motion.still = ui.setting("reduced_motion") == true
  local lean = touch or ui.setting("graphics_preset") == "performance"
  for _, element in ipairs({ page, screen }) do
    element:set_class("life", not motion.still)
    element:set_class("lean", lean)
  end
  for name, action in pairs(Keys) do
    pad_key.set(document, "key-" .. name, action)
  end
  pad_key.set(document, "key-back", ui.device() == "gamepad" and "cancel" or "map_back")
  key_pair.show_once(document, "key-next", "tab_previous", "tab_next")
  for _, name in ipairs({ "left", "down", "right" }) do
    key_pair.show_once(document, "key-" .. name, "move_up", Keys[name])
  end
  view.chosen = math.max(0, math.min(view.chosen, #notebook.entries - 1))
  draw_goal(document)
  entries.draw(document, view.design, view.chosen, view.fresh)
  draw_entry(document)
end

-- The entry with something new, else the first one still to be found.
local function first_entry()
  for at = 1, #notebook.entries do
    if view.fresh[at] ~= nil then
      return at - 1
    end
  end
  for at, entry in ipairs(notebook.entries) do
    if entry.level < notebook.Done then
      return at - 1
    end
  end
  return 0
end

local function open_page(document)
  read()
  view.chosen = first_entry()
  view.shown = notebook.goal
  draw(document)
  ui.send(commands.NotebookAction, "seen")
end

function on_show(document)
  fitted = nil
  motion.finish()
  view.design = designs.now()
  fit(document)
  open_page(document)
  designs.open(document, view.design)
  reveal(document, 1)
end

function on_hide()
  motion.finish()
end

function on_setting(document, name)
  if name == "notebook.revision" then
    if ui.setting("notebook.goal") ~= view.shown then
      local forward = (tonumber(ui.setting("notebook.goal")) or 0) > (view.shown or 0)
      open_page(document)
      reveal(document, designs.turn(document, view.design, forward) + 0.2)
    end
  elseif name == "notebook_style" or name == "reduced_motion" then
    fitted = nil
    motion.finish()
    draw(document)
  end
end

function on_language(document)
  motion.finish()
  notebook.read()
  draw(document)
end

function on_device(document)
  draw(document)
end

function on_tick(document, seconds)
  fit(document)
  if detail.unit ~= nil then
    -- A slow machine lays out once in many ticks: measured for as long as the page is open.
    writing.measure()
    writing.tick(document, detail.unit)
    detail.tick(document)
  end
  motion.tick(seconds)
end

function pick(document, slot)
  if slot == view.chosen or notebook.entries[slot + 1] == nil then
    return
  end
  motion.finish()
  local forward = slot > view.chosen
  view.chosen = slot
  local waits = designs.turn(document, view.design, forward)
  draw_entry(document)
  reveal(document, waits + 0.1)
end

function turn_goal(step)
  if notebook.goals > 1 then
    motion.finish()
    ui.send(commands.NotebookAction, step > 0 and "next" or "previous")
  end
end

function open_goal(index)
  if index ~= notebook.goal - 1 then
    motion.finish()
    ui.send(commands.NotebookAction, "goal:" .. (index + 1))
  end
end

function close_notebook()
  ui.hide(Name)
end

function on_action(document, action)
  if Steps[action] then
    pick(document, (view.chosen + Steps[action]) % notebook.Slots)
  elseif action == "tab_next" or action == "tab_previous" then
    turn_goal(action == "tab_next" and 1 or -1)
  elseif action == "cancel" or action == "menu" or action == "map_back" then
    close_notebook()
  end
  return true
end
