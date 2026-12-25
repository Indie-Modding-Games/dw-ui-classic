-- The bars round the world map: where the view is, the clock, the friends, the levels, the hints of
-- the keys and the tools.

map_bars = {}

local PlayerSlots = 3
local Levels = { "world", "island", "zone" }
local ToolKeys =
  { home = "map_home", filters = "map_filters", search = "map_search", legend = "map_legend" }
-- Their own signs say which keys they are, but not which buttons of a pad.
local ZoomKeys = { zoom_out = "map_zoom_out", zoom_in = "map_zoom_in" }

-- The least room between the bottom row's boxes, in dp.
local BarGap = 12

local whole, is, show, write = map_text.whole, map_text.is, map_text.show, map_text.write

local function draw_crumbs(document, level)
  local world = is("world_map.world")
  local names = {
    world = world and t("world_map.level_world") or "",
    land = level ~= "world" and map_text.behind("world_map.land_key") or "",
    zone = level == "zone" and map_text.name("world_map.zone_key") or "",
  }
  local on = level == "island" and "land" or level
  for part, name in pairs(names) do
    write(document, "crumb-" .. part, name)
    document:get("crumb-" .. part):set_class("on", part == on)
  end
  show(document, "turn-land", world and names.land ~= "")
  show(document, "turn-zone", names.zone ~= "")
end

local function draw_levels(document, level)
  show(document, "level-world", is("world_map.world"))
  for _, name in ipairs(Levels) do
    document:get("level-" .. name):set_class("on", name == level)
  end
end

local function draw_mates(document)
  local players = whole("world_map.players")
  show(document, "mates", players > 0)
  map_text.rows(document, "mate-", PlayerSlots, players, function(element, row)
    local prefix = "world_map.player." .. row .. "."
    map_marks.face(document, "mate-face-", "mate-letter-", row)
    local name = map_marks.player_name(row)
    if is(prefix .. "fighting") then
      name = name .. " (" .. t("world_map.fighting") .. ")"
    end
    document:get("mate-name-" .. row):set_text(name)
    element:set_class("picked", is(prefix .. "picked"))
  end)
end

local function draw_clock(document)
  local now = clock.now()
  document:get("clock-day"):set_text(t("hud.minimap.day", { day = now.day }))
  document:get("clock-time"):set_text(t("hud.clock.time", {
    hour = string.format("%02d", now.hour),
    minute = string.format("%02d", now.minute),
  }))
  map_text.wear(document:get("clock-sky"), "clock-sky", now.night and "moon" or "sun")
end

local function hint(document, name, action, text)
  show(document, "hint-" .. name, text ~= nil)
  if text ~= nil then
    pad_key.set(document, "hint-" .. name .. "-key", action)
    document:get("hint-" .. name .. "-text"):set_text(text)
  end
end

local function draw_hints(document, level)
  local card = ui.setting("world_map.card") or "none"
  local open = card ~= "none" and card ~= ""
  local picked = false
  for row = 0, whole("world_map.players") - 1 do
    if is("world_map.player." .. row .. ".picked") then
      picked = true
      hint(
        document,
        "enter",
        "confirm",
        t("world_map.go_to", { name = map_marks.player_name(row) })
      )
    end
  end
  if not picked then
    hint(document, "enter", "confirm", t(level == "zone" and "world_map.look" or "world_map.enter"))
  end
  local pad = ui.device() == "gamepad"
  local back = pad and "cancel" or "map_back"
  hint(document, "move", "nav_up", t("world_map.move"))
  show(document, "hint-move-key", pad)
  show(document, "hint-move-arrows", not pad)
  hint(document, "goal", "map_goal", t("world_map.goal"))
  if open then
    hint(document, "back", back, t("world_map.release"))
  elseif level == "zone" then
    hint(document, "back", back, t("world_map.zoom_out"))
  else
    hint(document, "back", "world_map", t("world_map.close"))
  end
end

local function draw_tools(document)
  for name, action in pairs(ToolKeys) do
    pad_key.set(document, "tool-" .. name .. "-key", action)
  end
  for name, action in pairs(ZoomKeys) do
    show(document, "tool-" .. name .. "-key", ui.device() == "gamepad")
    pad_key.set(document, "tool-" .. name .. "-key", action)
  end
  document:get("tool-filters"):set_class("on", is("world_map.filters_open"))
  document:get("tool-search"):set_class("on", is("world_map.search_open"))
  document:get("tool-legend"):set_class("on", is("world_map.legend_open"))
end

-- The bottom row drawn smaller when its three boxes are wider than the window.
function map_bars.fit(document)
  local bar = document:get("bar")
  local _, _, room = bar:rect()
  local size = tonumber(bar:attribute("data-size")) or 1
  local taken = 0
  for _, id in ipairs({ "levels", "hints", "tools" }) do
    local _, _, width = document:get(id):rect()
    taken = taken + (width > 0 and width + BarGap or 0)
  end
  if room <= 0 or taken <= 0 then
    return
  end
  local wanted = string.format("%.2f", math.floor(100 * math.min(1, size * room / taken)) / 100)
  if bar:attribute("data-size") ~= wanted then
    bar:set_attribute("data-size", wanted)
    bar:set_property("font-size", wanted .. "em")
  end
end

function map_bars.draw(document)
  local level = ui.setting("world_map.level") or "island"
  draw_crumbs(document, level)
  draw_levels(document, level)
  draw_mates(document)
  draw_clock(document)
  draw_hints(document, level)
  draw_tools(document)
end
