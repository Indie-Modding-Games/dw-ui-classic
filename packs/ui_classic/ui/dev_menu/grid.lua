-- The lists with pictures (items, species, maps): a pool of cells over the list that passes the
-- group and what is typed (dev_menu.filter, which the game writes). Each list keeps its group, its
-- place and its chosen entry.

dev_grid = {}

local Cells = 20
local Most = 99
local MoneyMost = 999999
local MoneyStep = 1000

local function level_key(level)
  return "pause_menu.chart_level." .. level
end

local Lists = {
  items = {
    columns = 5,
    rows = 4,
    groups = {
      { key = "dev_menu.all" },
      { key = "dev_menu.group.recovery", value = 0 },
      { key = "dev_menu.group.medicine", value = 1 },
      { key = "dev_menu.group.food", value = 2 },
      { key = "dev_menu.group.discs", value = 3 },
      { key = "dev_menu.group.growth", value = 4 },
      { key = "dev_menu.group.others", value = 5 },
    },
  },
  species = {
    columns = 5,
    rows = 4,
    groups = {
      { key = "dev_menu.all" },
      { key = level_key(1), value = 1 },
      { key = level_key(2), value = 2 },
      { key = level_key(3), value = 3 },
      { key = level_key(4), value = 4 },
      { key = level_key(5), value = 5 },
    },
  },
  maps = { columns = 4, rows = 3, groups = {} },
}

local name = "items"
local amount = 1
local shown = {}
local dirty = true
local states = {}
for list in pairs(Lists) do
  states[list] = { group = 1, top = 0, at = 1 }
end

local function state()
  return states[name]
end

local function entry_name(base, id)
  local key = ui.setting(base .. "name") or ""
  local form = ui.setting(base .. "form") or ""
  local text = key ~= "" and t(key) or id
  if form ~= "" then
    text = t(form, { name = text, number = math.floor(ui.setting(base .. "number") or 0) })
  end
  return text
end

local function read_entries()
  local entries = {}
  local group = (Lists[name].groups[state().group] or {}).value
  local filter = ui.lower(dev_facts.text("filter"))
  for index = 0, dev_facts.number(name .. ".count") - 1 do
    local base = "dev_menu." .. name .. "." .. index .. "."
    local id = ui.setting(base .. "id") or ""
    local mark = ui.setting(base .. "group")
    if group == nil or mark == group then
      local text = entry_name(base, id)
      if filter == "" or string.find(ui.lower(text), filter, 1, true) ~= nil then
        entries[#entries + 1] = { id = id, name = text, base = base }
      end
    end
  end
  return entries
end

local function rows_past()
  local list = Lists[name]
  return math.max(0, math.ceil(#shown / list.columns) - list.rows)
end

local function cell_count()
  return Lists[name].columns * Lists[name].rows
end

local function entry_at(cell)
  return cell <= cell_count() and shown[state().top * Lists[name].columns + cell] or nil
end

local function owned()
  local counts = {}
  if name == "items" then
    for slot = 0, bag.count() - 1 do
      local item = bag.field(slot, "name")
      if type(item) == "string" and item ~= "" then
        counts[t(item)] = math.floor(bag.field(slot, "count") or 0)
      end
    end
  end
  return counts
end

local function write_picture(document, id, entry)
  local image = document:get(id .. "-picture")
  local letter = document:get(id .. "-letter")
  if name == "species" then
    dev_facts.face(document, id .. "-picture", id .. "-letter", entry.id, entry.name)
    return
  end
  local source = ui.setting(entry.base .. "picture") or ""
  image:set_class("hidden", source == "")
  letter:set_class("hidden", source ~= "")
  if source == "" then
    letter:set_text(string.match(entry.name, utf8.charpattern) or "")
  elseif name == "items" then
    disc_art.set(image, source, ui.setting(entry.base .. "picture_rect") or "")
  else
    image:set_attribute("src", source)
    image:set_attribute("rect", "")
  end
end

local function write_cells(document)
  local counts = owned()
  local current = dev_facts.text(name == "maps" and "map" or "partner.species")
  for cell = 1, Cells do
    local id = "cell-" .. cell
    local entry = entry_at(cell)
    document:get(id):set_class("hidden", entry == nil)
    if entry ~= nil then
      write_picture(document, id, entry)
      dev_facts.write(document, id .. "-name", entry.name)
      local count = counts[entry.name] or 0
      document:get(id .. "-count"):set_text(count > 0 and "x" .. count or "")
      document:get(id):set_class("now", name ~= "items" and entry.id == current)
    end
  end
  document:get("nothing"):set_class("hidden", #shown > 0)
end

local function write_rail(document)
  local past = rows_past()
  document:get("cells-rail"):set_class("still", past == 0)
  local rows = Lists[name].rows
  local size = 100 * rows / (rows + past)
  local thumb = document:get("cells-rail-thumb")
  thumb:set_property("height", string.format("%.1f%%", size))
  thumb:set_property(
    "top",
    string.format("%.1f%%", past > 0 and (100 - size) * state().top / past or 0)
  )
end

local function chosen_text()
  if name == "items" then
    return ""
  end
  local wanted = dev_facts.text(name == "maps" and "map" or "partner.species")
  for index = 0, dev_facts.number(name .. ".count") - 1 do
    local base = "dev_menu." .. name .. "." .. index .. "."
    if ui.setting(base .. "id") == wanted then
      return t("dev_menu.now", { name = entry_name(base, wanted) })
    end
  end
  return ""
end

local function write_filters(document)
  for chip = 1, 8 do
    local group = Lists[name].groups[chip]
    local element = document:get("chip-" .. chip)
    element:set_class("hidden", group == nil)
    element:set_class("on", chip == state().group)
    if group ~= nil then
      dev_facts.write(document, "chip-" .. chip .. "-text", t(group.key))
    end
  end
  local filter = dev_facts.text("filter")
  local typing = dev_facts.on("filtering")
  local empty = filter == "" and not typing
  document:get("search"):set_class("on", typing or filter ~= "")
  dev_facts.write(document, "search-text", empty and t("dev_menu.search") or filter)
  document:get("search-caret"):set_class("hidden", not typing)
end

function dev_grid.show(document, list)
  name = list
  dirty = true
  for each in pairs(Lists) do
    document:get("page-grid"):set_class(each, each == list)
  end
  if dev_facts.text("filter") ~= "" then
    ui.send(commands.DevMenuFilter, "clear")
  end
end

function dev_grid.changed()
  dirty = true
end

function dev_grid.refresh(document)
  if dirty then
    dirty = false
    shown = read_entries()
    state().top = math.min(state().top, rows_past())
  end
  document:get("tool-amount"):set_class("hidden", name ~= "items")
  document:get("tool-money"):set_class("hidden", name ~= "items")
  document:get("now-chosen"):set_class("hidden", name == "items")
  dev_facts.write(document, "now-chosen-text", chosen_text())
  dev_facts.write(document, "amount-value", tostring(amount))
  dev_facts.write(document, "money-value", dev_facts.grouped(dev_facts.number("money")))
  for _, value in ipairs({ 1, 10, 99 }) do
    document:get("amount-" .. value):set_class("on", amount == value)
  end
  write_filters(document)
  write_cells(document)
  write_rail(document)
end

function dev_grid.ids()
  local ids = {}
  if name == "items" then
    ids = { "amount", "amount-1", "amount-10", "amount-99", "money", "money-full" }
  end
  for chip = 1, #Lists[name].groups do
    ids[#ids + 1] = "chip-" .. chip
  end
  ids[#ids + 1] = "search"
  for cell = 1, cell_count() do
    if entry_at(cell) ~= nil then
      ids[#ids + 1] = "cell-" .. cell
    end
  end
  return ids
end

-- The cell of the entry chosen last, brought into view.
function dev_grid.first()
  local place = state()
  local columns = Lists[name].columns
  local at = math.max(1, math.min(place.at, #shown))
  local row = math.floor((at - 1) / columns)
  if row < place.top or row >= place.top + Lists[name].rows then
    place.top = math.min(row, rows_past())
  end
  return #shown > 0 and "cell-" .. (at - place.top * columns) or "search"
end

function dev_grid.look(_document, cell)
  state().at = state().top * Lists[name].columns + cell
end

local runs = {
  items = function(entry)
    local had = owned()[entry.name] or 0
    dev_facts.run({ string.format('give_item("%s %d")', entry.id, amount) }, function()
      local given = (owned()[entry.name] or 0) - had
      return given > 0 and t("dev_menu.item_given", { name = entry.name, count = given }) or nil
    end)
  end,
  species = function(entry)
    dev_facts.run({ string.format('evolve("%s")', entry.id) }, entry.name)
  end,
  maps = function(entry)
    dev_facts.run({ string.format('warp("%s")', entry.id) }, entry.name)
  end,
}

function dev_grid.choose(document, cell)
  local entry = entry_at(cell)
  if entry ~= nil then
    dev_grid.look(document, cell)
    runs[name](entry)
    refresh_menu()
  end
end

function dev_grid.pick_group(_document, chip)
  local place = state()
  place.group, place.top, place.at = chip, 0, 1
  dirty = true
  refresh_menu()
end

function dev_grid.search(_document)
  ui.send(commands.DevMenuFilter, dev_facts.on("filtering") and "close" or "open")
end

function dev_grid.filter_changed()
  local place = state()
  place.top, place.at = 0, 1
  dirty = true
end

function dev_grid.set_amount(_document, value)
  amount = value
  refresh_menu()
end

local function set_money(money)
  money = math.max(0, math.min(MoneyMost, money))
  local line = string.format('story_set("money %d")', money)
  dev_facts.run({ line }, dev_quick.money_text)
  refresh_menu()
end

function dev_grid.fill_money(_document)
  set_money(MoneyMost)
end

function dev_grid.step(document, id, step)
  if id == "money" then
    set_money(dev_facts.number("money") + step * MoneyStep)
  else
    dev_grid.set_amount(document, (amount - 1 + step) % Most + 1)
  end
end

function dev_grid.turn(_document, step)
  local place = state()
  local top = math.max(0, math.min(rows_past(), place.top + step))
  local moved = top ~= place.top
  place.top = top
  if moved then
    refresh_menu()
  end
  return moved
end

function dev_grid.wheel(document, event)
  dev_grid.turn(document, event.wheel > 0 and 1 or -1)
end

-- Up and down at the edge of the cells bring the next row of the list, under the same column.
function dev_grid.action(document, id, action)
  if id == "amount" or id == "money" then
    if action == "left" or action == "right" then
      dev_grid.step(document, id, action == "left" and -1 or 1)
      return true
    end
    return false
  end
  local cell = tonumber(string.match(id, "^cell%-(%d+)$"))
  if cell == nil then
    return false
  end
  local columns = Lists[name].columns
  local row = math.floor((cell - 1) / columns)
  if action == "up" and row == 0 then
    return dev_grid.turn(document, -1)
  elseif action == "down" and row == Lists[name].rows - 1 then
    if dev_grid.turn(document, 1) and entry_at(cell) == nil then
      dev_cursor.take(document, "cell-" .. (#shown - state().top * columns))
    end
    return true
  end
  return false
end
