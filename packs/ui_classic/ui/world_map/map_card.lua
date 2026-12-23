-- The world map's card: a land, a zone or a place, with what the player knows of it and what can be
-- done from here (world_map.card*, world_map.way.<n>).

map_card = {}

local ServiceSlots = 12
local WaySlots = 10
local GoalTexts = { set = "goal_set", clear = "goal_clear" }

local whole, is, show, write = map_text.whole, map_text.is, map_text.show, map_text.write

local function setting(name)
  return ui.setting("world_map.card" .. name) or ""
end

local function joined(parts)
  local kept = {}
  for _, part in ipairs(parts) do
    if part ~= "" then
      kept[#kept + 1] = part
    end
  end
  return table.concat(kept, " · ")
end

-- Under a place's name: what it lies under or inside, else its zone, and how many maps it has.
local function place_note()
  local note, of = setting("_note"), map_text.of(setting("_of"))
  local maps = whole("world_map.card_maps")
  if note == "unvisited" or note == "next" then
    return joined({ of, t("world_map.legend_unknown") })
  end
  if note == "below" or note == "inside" then
    of = t("world_map." .. note, { name = of ~= "" and of or map_text.Unknown })
  end
  return joined({ of, maps > 1 and t("world_map.maps", { count = maps }) or "" })
end

local function about()
  local note = setting("_note")
  if setting("") == "zone" and (note == "next" or note == "unknown") then
    return t("world_map.about_" .. note)
  end
  return map_text.of(setting("_about"))
end

local function draw_count(document, kind)
  local done, total = whole("world_map.card_done"), whole("world_map.card_total")
  local shown = kind ~= "place" and total > 0
  local text = kind == "land" and "zones_found"
    or total == 1 and "place_visited"
    or "places_visited"
  write(document, "card-count", shown and map_text.counted(text, done, total) or "")
  show(document, "card-bar", shown)
  if shown then
    document:get("card-fill"):set_property("width", string.format("%.1f%%", done / total * 100))
  end
end

local function draw_services(document)
  local services = map_text.words(setting("_services"))
  show(document, "services", #services > 0)
  map_text.rows(document, "service-", ServiceSlots, #services, function(element, row)
    map_text.wear(element, "service-" .. row, services[row + 1])
    document:get("service-name-" .. row):set_text(t("world_map.service." .. services[row + 1]))
  end)
end

local function draw_ways(document)
  local ways = whole("world_map.ways")
  show(document, "ways-title", ways > 0)
  show(document, "ways", ways > 0)
  map_text.rows(document, "way-", WaySlots, ways, function(element, row)
    local prefix = "world_map.way." .. row .. "."
    local kind, side = ui.setting(prefix .. "kind"), ui.setting(prefix .. "side")
    map_text.wear(element, "way-" .. row, "to-" .. side)
    document:get("way-name-" .. row):set_text(map_text.name(prefix .. "name"))
    document
      :get("way-side-" .. row)
      :set_text(t(kind == "walk" and "world_map.side." .. side or "world_map.way." .. kind))
  end)
end

local function draw_acts(document)
  show(document, "act-enter", is("world_map.card_enter"))
  local goal = GoalTexts[setting("_goal")]
  write(document, "act-goal", goal and t("world_map." .. goal) or "")
  local player = whole("world_map.card_player")
  local name = player >= 0 and map_marks.player_name(player) or ""
  write(document, "act-join", name ~= "" and t("world_map.go_to", { name = name }) or "")
end

function map_card.draw(document)
  local kind = setting("")
  local shown = kind ~= "" and kind ~= "none"
  show(document, "card", shown)
  if not shown then
    return
  end
  document:get("card-name"):set_text(map_text.name("world_map.card_key"))
  write(document, "card-note", kind == "place" and place_note() or "")
  write(document, "card-about", about())
  draw_count(document, kind)
  draw_services(document)
  draw_ways(document)
  show(document, "card-bird", is("world_map.card_bird"))
  draw_acts(document)
end
