-- The calendar, a dwe improvement: the year's cups on the thirty slabs of the arena's floor. It
-- opens over the pause menu (ui.show("calendar", true)) on today. The arrows choose the day, the
-- tab keys the cup.

local Name = "calendar"
-- The page's size in its own units, its picture's, and how many units one rem is.
local Width, Height = 1832, 997
local PictureWidth, PictureHeight = 2340, 1150
local Bleed = 254
local UnitsPerRem = 20
-- What a finger's bigger plates reach to, and the room kept after them.
local TouchReach, TouchMargin = 1896, 30
-- A wider window has dark sides.
local WidestWindow = 2.4
local Columns = 6
local Steps = { left = -1, right = 1, up = -Columns, down = Columns }

local view = { day = 1, cup = 1, first = 0 }
local fitted = nil

local function fit(document)
  local _, _, width, height = document:get("screen"):rect()
  if width <= 0 or height <= 0 then
    return
  end
  local touch = touch_input.active()
  local seen = math.min(width, height * WidestWindow)
  local across = touch and TouchReach + TouchMargin or Width
  local unit = math.max(math.min(seen / across, height / Height), seen / PictureWidth)
  local left = (seen / unit - Width) / 2
  if touch then
    left = math.max(0, math.min(Bleed, (seen / unit - TouchReach - TouchMargin) / 2))
  end
  local below = height / unit
  local top = below < Height and (below - Height) / 2 or math.max(0, (below - PictureHeight) / 2)
  local key = string.format("%.4f %.2f %.2f", unit, left, top)
  if fitted == key then
    return
  end
  fitted = key
  view.unit = unit
  document:set_property("font-size", string.format("%.3fdp", unit * UnitsPerRem))
  local page = document:get("page")
  page:set_property("left", string.format("%.2fdp", left * unit + (width - seen) / 2))
  page:set_property("top", string.format("%.2fdp", top * unit))
  page:set_class("unfit", false)
  writing.measure()
end

local function draw_head(document)
  local text = t("calendar.date", {
    year = math.floor(tonumber(ui.setting("hud.clock.year")) or 1),
    day = cups.today(),
  })
  local season = ui.setting("season")
  if season ~= nil and season ~= "" then
    text = text .. " · " .. t("pause_menu.season." .. season)
  end
  writing.put(document, "date", text, touch_input.active() and 480 or 504)
end

local function draw_card(document)
  view.first = card.draw(document, view.day, view.cup)
end

-- The day's special cup when it is known, else its first one.
local function first_cup(day)
  for at, cup in ipairs(cups.on(day)) do
    if cup.known and cup.letter == nil then
      return at
    end
  end
  return 1
end

function pick_day(document, day)
  view.day, view.cup = day, first_cup(day)
  slabs.choose(document, day)
  draw_card(document)
end

function pick_cup(document, slot)
  view.cup = view.first + slot + 1
  draw_card(document)
end

local function next_cup(document, step)
  local count = #cups.on(view.day)
  if count > 1 then
    view.cup = (view.cup - 1 + step) % count + 1
    draw_card(document)
  end
end

local function draw(document)
  local touch = touch_input.active()
  document:get("page"):set_class(touch_input.layout_class, touch)
  draw_head(document)
  slabs.draw(document)
  life.draw(document)
  strips.keys(document)
  strips.draw(document)
  view.cup = math.max(1, math.min(view.cup, #cups.on(view.day)))
  slabs.choose(document, view.day)
  draw_card(document)
end

function on_show(document)
  view.day = cups.today()
  view.cup = first_cup(view.day)
  fit(document)
  draw(document)
end

function on_setting(document, name)
  if name == "calendar.revision" then
    if view.told == nil then
      view.cup = first_cup(view.day)
    end
    view.told = true
    draw(document)
  end
end

function on_hide()
  view.told = nil
end

function on_language(document)
  draw(document)
end

function on_device(document)
  fitted = nil
  draw(document)
end

function on_tick(document)
  fit(document)
  if view.unit ~= nil then
    -- A slow machine lays out once in many ticks: measured for as long as the page is open.
    writing.measure()
    writing.tick(document, view.unit)
  end
end

function close_calendar()
  ui.hide(Name)
end

function on_action(document, action)
  if Steps[action] then
    pick_day(document, cups.day_after(view.day, Steps[action]))
  elseif action == "tab_next" or action == "tab_previous" then
    next_cup(document, action == "tab_next" and 1 or -1)
  elseif action == "cancel" or action == "menu" then
    close_calendar()
  end
  return true
end
