-- The world map (the world_map key, M), a dwe improvement. The game draws the island, its roads and
-- its points, moves the view and publishes what goes over it as the settings world_map.*
-- (dw-engine's apps/docs/modules/apps/game.md#world-map); this document draws the names, the marks
-- and the panels. world_map.revision goes up when the panels change and world_map.view_revision
-- when what stands on the map does; pan_x and pan_y move all of it.
--
-- Every button goes to the game: the tools as world_map_tool, the arrows, confirm and cancel as
-- world_map_action. The game keeps the pointer for the map except over the panels listed here.

local Panels = "top clock close mates route levels legend hints tools filters card search "
  .. "player-0 player-1 player-2"
-- What the game draws in the skin's colours: accent, ring, road, road's edge and the sea's tint, as
-- rrggbbaa, then saturation, contrast and the size of the names.
local Looks = {
  pixel = "ffe45cff 171d33ff fff1bfff 3a2a1cff 1b46b057 1 1 1",
  original = "ffe45cff 20262bff f6e9bdff 2a2620ff 2c6a626b 0.88 1.05 1.08",
  modern = "ffb44dff 10161dff ffffffff 1a2430ff 1b6f8f00 1 1 0.86",
  devvago = "ffe45cff 0b2444ff e9f5ffff 0b2444ff 0a7be85c 1 1 1.08",
}
local Tools = {
  map_zoom_in = "zoom_in",
  map_zoom_out = "zoom_out",
  map_home = "home",
  map_goal = "goal",
  map_filters = "filters",
  map_search = "search",
  map_legend = "legend",
  map_friend = "friend",
}
local Directions = { up = true, down = true, left = true, right = true, confirm = true }

local function draw_panels(document)
  map_bars.draw(document)
  map_card.draw(document)
  map_panels.draw(document)
  map_names.measure(document)
end

local function draw_view(document)
  map_names.pan(document)
  map_names.draw(document)
  map_marks.draw(document)
end

local function refresh(document)
  document:get("screen"):set_class(touch_input.layout_class, touch_input.active())
  draw_panels(document)
  draw_view(document)
end

function on_show(document)
  ui.report("world_map.look", Looks[ui.layout("look")] or Looks.modern)
  ui.report("world_map.panels", Panels)
  ui.report("world_map.fingers", "own")
  map_text.undress()
  map_names.forget()
  map_panels.open(document)
  refresh(document)
end

function on_setting(document, name)
  if name == "world_map.revision" then
    draw_panels(document)
  elseif name == "world_map.view_revision" then
    draw_view(document)
  elseif name == "world_map.pan_x" or name == "world_map.pan_y" or name == "world_map.top" then
    map_names.pan(document)
  end
end

function on_tick(document, seconds)
  map_marks.lay(document)
  map_bars.fit(document)
  map_panels.tick(document, seconds)
end

function on_language(document)
  map_names.forget()
  refresh(document)
end

function on_device(document)
  refresh(document)
end

function tool(name)
  ui.send(commands.WorldMapTool, name)
end

function close_map()
  ui.send(commands.WorldMapAction, "menu")
end

function level(number)
  ui.send(commands.WorldMapLevel, number)
end

function filter(row)
  ui.send(commands.WorldMapFilter, row)
end

function letter(row)
  ui.send(commands.WorldMapWrite, ui.setting("world_map.letter." .. row .. ".text"))
end

function erase()
  ui.send(commands.WorldMapWrite, "")
end

function result(row)
  ui.send(commands.WorldMapResult, row)
end

function way(row)
  ui.send(commands.WorldMapWay, row)
end

function show_player(row)
  ui.send(commands.WorldMapPlayer, row)
end

function go_to(row)
  if row >= 0 and map_text.is("world_map.player." .. row .. ".go") then
    ui.send(commands.WorldMapGoTo, map_text.number("world_map.player." .. row .. ".id"))
  end
end

function join()
  go_to(map_text.whole("world_map.card_player"))
end

function on_action(_document, action)
  if Tools[action] then
    ui.send(commands.WorldMapTool, Tools[action])
  elseif action == "map_back" then
    ui.send(commands.WorldMapAction, "cancel")
  elseif Directions[action] or action == "cancel" then
    ui.send(commands.WorldMapAction, action)
  end
  return true
end
