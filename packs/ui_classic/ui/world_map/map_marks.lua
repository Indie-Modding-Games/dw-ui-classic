-- Who and what stands on the world map: the player's partner, the friends of a co-op game, the
-- goal's flag, and the two plates, one that says where the player is and one that tells of the
-- pointed point.

map_marks = {}

local PlayerSlots = 3
local MostServices = 3
local Notes = {
  next = "note_next",
  unknown = "note_unknown",
  unvisited = "legend_unknown",
  visited = "note_visited",
  all_visited = "note_all",
}

local number, is, show = map_text.number, map_text.is, map_text.show

function map_marks.player_name(row)
  local prefix = "world_map.player." .. row .. "."
  local name = ui.setting(prefix .. "name") or ""
  local key = ui.setting(prefix .. "name_key") or ""
  if name == "" and key ~= "" then
    name = t(key, { number = map_text.whole(prefix .. "number") })
  end
  return name
end

-- The partner's portrait of a player, or the first letter of the player's name.
function map_marks.face(document, face, letter, row)
  local species = ui.setting("world_map.player." .. row .. ".partner")
  local drawn = map_portraits.draw(document, face .. row, species)
  show(document, letter .. row, not drawn):set_text(
    map_portraits.first_letter(map_marks.player_name(row))
  )
end

local function draw_player(document, row)
  local prefix = "world_map.player." .. row .. "."
  local shown = row < map_text.whole("world_map.players") and is(prefix .. "shown")
  local stand = show(document, "player-" .. row, shown)
  if shown then
    stand:set_class("picked", is(prefix .. "picked"))
    stand:set_class("fighting", is(prefix .. "fighting"))
    map_marks.face(document, "player-face-", "player-letter-", row)
    map_names.put(stand, number(prefix .. "left"), number(prefix .. "top"))
  end
end

local function draw_me(document)
  local drawn = map_portraits.draw(document, "me-face", ui.setting("world_map.partner"))
  show(document, "me-dot", not drawn)
  map_names.put(document:get("me"), number("world_map.me_x"), number("world_map.me_y"))
  document:get("me-name"):set_text(map_text.behind("world_map.me_key"))
  local full = is("world_map.me_full")
  document:get("me-plate"):set_class("tag", not full)
  show(document, "me-note", full)
  show(document, "me-plate", is("world_map.me_plate") and map_text.behind("world_map.me_key") ~= "")
end

local function draw_goal(document)
  local goal = show(document, "goal", is("world_map.goal"))
  map_names.put(goal, number("world_map.goal_x"), number("world_map.goal_y"))
end

local function services()
  local names = {}
  for _, service in ipairs(map_text.words(ui.setting("world_map.plate_services"))) do
    if #names < MostServices then
      names[#names + 1] = t("world_map.service." .. service)
    end
  end
  return table.concat(names, ", ")
end

local function plate_note()
  local note = ui.setting("world_map.plate_note")
  if note == "some" then
    local done, total =
      map_text.whole("world_map.plate_done"), map_text.whole("world_map.plate_total")
    return map_text.counted("places", done, total)
  end
  return Notes[note] and t("world_map." .. Notes[note]) or services()
end

local function draw_plate(document)
  local shown = is("world_map.plate")
  show(document, "plate", shown)
  if shown then
    document:get("plate-name"):set_text(map_text.name("world_map.plate_key"))
    map_text.write(document, "plate-note", plate_note())
  end
end

function map_marks.draw(document)
  for row = 0, PlayerSlots - 1 do
    draw_player(document, row)
  end
  draw_me(document)
  draw_goal(document)
  draw_plate(document)
end

local function lay(document, id)
  local left, top = map_names.corner()
  local name = "world_map." .. string.gsub(id, "-", "_")
  map_names.put(document:get(id), left + number(name .. "_x"), top + number(name .. "_y"))
end

-- Every frame: the game puts the plates where they cover no panel.
function map_marks.lay(document)
  lay(document, "me-plate")
  lay(document, "plate")
end
