-- The names and the services over the drawn world map. The game says which ones show and where, in
-- pixels from the chart's corner (world_map.label.<n>, world_map.badge.<n>); the corner itself
-- moves with world_map.pan_x and pan_y, so dragging the map moves one element. The game keeps the
-- names apart, for which it asks how wide each one is in this skin's font (world_map.name.<n>).

map_names = {}

local LabelSlots = 64
local BadgeSlots = 48
local number = map_text.number

local function put(element, left, top)
  element:set_property("left", string.format("%.1fpx", left))
  element:set_property("top", string.format("%.1fpx", top))
end

map_names.put = put

function map_names.corner()
  return number("world_map.pan_x"), number("world_map.pan_y") + number("world_map.top")
end

function map_names.pan(document)
  put(document:get("chart"), map_names.corner())
end

local function draw_label(element, row)
  local prefix = "world_map.label." .. row .. "."
  element:set_text(map_text.behind(prefix .. "name"))
  element:set_property("font-size", string.format("%.1fpx", number(prefix .. "size")))
  element:set_class("zone", map_text.is(prefix .. "zone"))
  element:set_class("dim", map_text.is(prefix .. "dim"))
  put(element, number(prefix .. "x"), number(prefix .. "y"))
end

local function draw_badge(element, row)
  local prefix = "world_map.badge." .. row .. "."
  map_text.wear(element, "badge-" .. row, ui.setting(prefix .. "service"))
  element:set_class("found", map_text.is(prefix .. "found"))
  put(element, number(prefix .. "x"), number(prefix .. "y"))
end

function map_names.draw(document)
  map_text.rows(document, "label-", LabelSlots, map_text.whole("world_map.labels"), draw_label)
  map_text.rows(document, "badge-", BadgeSlots, map_text.whole("world_map.badges"), draw_badge)
end

local told = ""

-- The names' widths, for the game to lay them out: a line each, with tabs between.
function map_names.measure(document)
  local font = document:get("label-0")
  local lines = {}
  for row = 0, map_text.whole("world_map.names") - 1 do
    local prefix = "world_map.name." .. row .. "."
    local text = map_text.behind(prefix .. "key")
    lines[#lines + 1] =
      string.format("%s\t%.3f\t%s", ui.setting(prefix .. "id"), font:text_width(text), text)
  end
  local report = table.concat(lines, "\n")
  if report ~= told then
    told = report
    ui.report("world_map.names", report)
  end
end

function map_names.forget()
  told = ""
end
