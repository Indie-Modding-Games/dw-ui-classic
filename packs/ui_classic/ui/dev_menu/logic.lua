-- The hidden developer menu (Ctrl+Shift+F9): sections on the left, the chosen one's page on the
-- right. Over the title (dev_menu.game false) only the switches show. Each page is a module that
-- says which controls it has (ids, first), what they show (refresh) and what a key does on one of
-- them (action); the cursor between them is dev_cursor's. All a page asks of the game goes through
-- dev_facts.run (commands.DevMenuRun: the game runs only the lines this menu offers).

local Sections = { "quick", "time", "items", "partner", "species", "maps", "settings" }
local Grids = { items = true, species = true, maps = true }

local Watched =
  { ["dev_menu.revision"] = true, ["dev_menu.filter"] = true, ["dev_menu.filtering"] = true }

local section = "quick"
local stale = true
-- The game answered: what it did is said on the next tick, once every value of the frame is in.
local answered = false
-- The keys that open the menu hold the one that cancels, and the Enter that ends the search is the
-- one that confirms: either this soon is theirs.
local Settling = 12
local settling = 0
local remembered = {}

local pages = {
  quick = dev_quick,
  time = dev_calendar,
  items = dev_grid,
  species = dev_grid,
  maps = dev_grid,
  partner = dev_values,
  settings = dev_values,
}

function refresh_menu()
  stale = true
end

local function nav_ids()
  local ids = {}
  for _, name in ipairs(Sections) do
    if name == "settings" or not dev_facts.at_title() then
      ids[#ids + 1] = "nav-" .. name
    end
  end
  if not dev_facts.at_title() then
    ids[#ids + 1] = "nav-save"
  end
  ids[#ids + 1] = "nav-close"
  return ids
end

local function page_ids()
  return pages[section].ids(section)
end

local function refresh_head(document)
  local title = dev_facts.at_title()
  document:get("now"):set_class("hidden", title)
  for _, name in ipairs({ "quick", "time", "items", "partner", "species", "maps", "save" }) do
    document:get("nav-" .. name):set_class("hidden", title)
  end
  document:get("rule-nav"):set_class("hidden", title)
  dev_facts.write(document, "now-day-text", dev_calendar.date_text())
  dev_facts.write(document, "now-hour-text", dev_facts.time())
  dev_facts.write(document, "now-speed-text", "x" .. dev_facts.number("clock_speed"))
  local bits = dev_facts.grouped(dev_facts.number("money")) .. " " .. t("common.bits")
  dev_facts.write(document, "now-money-text", bits)
end

local function refresh(document)
  stale = false
  refresh_head(document)
  for _, name in ipairs(Sections) do
    document:get("nav-" .. name):set_class("open", name == section)
  end
  document:get("page-grid"):set_class("hidden", not Grids[section])
  for _, name in ipairs({ "quick", "time", "partner", "settings" }) do
    document:get("page-" .. name):set_class("hidden", name ~= section)
  end
  pages[section].refresh(document, section)
  dev_facts.write(document, "done-text", dev_facts.said)
  document:get("said"):set_class("empty", dev_facts.said == "")
  document:get("said"):set_class("failed", dev_facts.failed)
end

local function fit_labels(document)
  for id in string.gmatch(document:get("stage"):attribute("texts") or "", "%S+") do
    dev_facts.fit(document, id)
  end
end

local function show_section(document, name)
  section = name
  if Grids[name] then
    dev_grid.show(document, name)
  end
  refresh(document)
  fit_labels(document)
end

function open_section(document, name)
  if name ~= section then
    show_section(document, name)
  end
  dev_cursor.take(document, "nav-" .. name)
end

local function enter_page(document)
  local ids = page_ids()
  local wanted = remembered[section]
  if Grids[section] or wanted == nil then
    wanted = pages[section].first(section)
    refresh(document)
  end
  for _, id in ipairs(ids) do
    if id == wanted then
      dev_cursor.take(document, id)
      return
    end
  end
  dev_cursor.take(document, pages[section].first(section))
end

function close_menu()
  ui.send(commands.DevMenuClose, true)
end

function save_now(_document)
  ui.send(commands.DevMenuClose, true)
  ui.send(commands.QuickSave, true)
end

local function turn_section(document, step)
  if dev_facts.at_title() then
    return
  end
  for index, name in ipairs(Sections) do
    if name == section then
      open_section(document, Sections[(index - 1 + step) % #Sections + 1])
      return
    end
  end
end

local function nav_action(document, id, action)
  if action == "cancel" then
    close_menu()
    return true
  end
  local name = string.match(id, "^nav%-(.+)$")
  local page = pages[name] ~= nil
  if action == "right" or (action == "confirm" and page) then
    enter_page(document)
    return true
  elseif action == "confirm" then
    (name == "save" and save_now or close_menu)(document)
    return true
  end
  local ids = nav_ids()
  for index, other in ipairs(ids) do
    if other == id and (action == "up" or action == "down") then
      local next = ids[(index - 1 + (action == "up" and -1 or 1)) % #ids + 1]
      local target = string.match(next, "^nav%-(.+)$")
      if pages[target] ~= nil and target ~= section then
        show_section(document, target)
      end
      dev_cursor.take(document, next)
      return true
    end
  end
  return false
end

local function page_action(document, id, action)
  if action == "cancel" then
    dev_cursor.take(document, "nav-" .. section)
    return true
  end
  local page = pages[section]
  if page.action ~= nil and page.action(document, id, action) then
    return true
  end
  if action == "confirm" then
    document:get(id):click()
    return true
  end
  local next = dev_cursor.next(document, page_ids(), id, action)
  if next ~= nil then
    remembered[section] = next
    dev_cursor.take(document, next)
  elseif action == "left" then
    dev_cursor.take(document, "nav-" .. section)
  end
  return true
end

local Moves = { up = true, down = true, left = true, right = true, confirm = true, cancel = true }

function on_action(document, action)
  if dev_facts.on("filtering") then
    if action == "cancel" or action == "up" or action == "down" then
      ui.send(commands.DevMenuFilter, action == "cancel" and "erase" or "close")
    end
    return true
  end
  if action == "tab_previous" or action == "tab_next" then
    turn_section(document, action == "tab_previous" and -1 or 1)
    return true
  end
  if not Moves[action] then
    return false
  elseif settling > 0 and (action == "cancel" or action == "confirm") then
    return true
  end
  local nav = dev_cursor.focused(document, nav_ids())
  if nav ~= nil then
    return nav_action(document, nav, action)
  end
  local id = dev_cursor.focused(document, page_ids())
  if id ~= nil then
    return page_action(document, id, action)
  end
  if action == "cancel" then
    close_menu()
  else
    dev_cursor.take(document, "nav-" .. section)
  end
  return true
end

function on_setting(_document, name)
  if name == "dev_menu.filter" then
    dev_grid.filter_changed()
  elseif name == "dev_menu.answer" then
    answered = true
  elseif name == "dev_menu.filtering" and not dev_facts.on("filtering") then
    settling = Settling
  end
  if Watched[name] or string.match(name, "^player%.chart%.") or not string.match(name, "%.") then
    stale = true
  end
end

function on_tick(document)
  settling = math.max(0, settling - 1)
  if answered then
    answered, stale = false, true
    dev_facts.answered()
  end
  if stale then
    refresh(document)
  end
  fit_text.tick()
  screen_fit.apply(document, document:get("stage"))
end

local function write_prompts(document)
  local prompts = {
    ["section-back"] = "tab_previous",
    ["section-next"] = "tab_next",
    ["change-left"] = "move_left",
    ["change-right"] = "move_right",
    confirm = "confirm",
    cancel = "cancel",
  }
  for id, prompt in pairs(prompts) do
    document:get("prompt-" .. id):set_prompt(prompt)
  end
end

function on_device(document)
  write_prompts(document)
end

function on_language(document)
  dev_grid.changed()
  show_section(document, section)
end

function on_show(document)
  settling = Settling
  dev_facts.said = ""
  dev_grid.changed()
  if dev_facts.at_title() then
    section = "settings"
  end
  write_prompts(document)
  show_section(document, section)
  dev_cursor.take(document, "nav-" .. section)
end
