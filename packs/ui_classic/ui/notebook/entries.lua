-- The goal's six entries, as each design draws them.

entries = {}

local Art = "/ui/notebook/art/"
-- The drawing of each level: pencil, ink, then colour; the board has photos and the map heads.
local Kinds = {
  book = { "pen", "ink", "col", "col" },
  board = { "pen", "sil", "pola", "pola" },
  map = { "col", "col", "head", "head" },
}
-- The map's place in the page, and how far apart two coins stay.
local MapLeft, MapTop, MapWidth, MapHeight = 72, 193, 1258, 785
local ApartAcross, ApartDown = 232, 196
local EdgeAcross, EdgeDown = 116, 84
local LabelRooms = { book = 258, board = 268, map = 222 }

function entries.picture(entry, kind)
  return entry.drawing .. "_" .. kind .. ".webp?downscale=smooth"
end

function entries.show(element, picture, fit)
  if picture == nil then
    element:set_property("decorator", "none")
  else
    element:set_property("decorator", string.format("image(%s %s)", picture, fit or "contain"))
  end
end

function entries.kind(design, level)
  return Kinds[design][level]
end

-- A photo fills its frame; a pencil drawing shows whole.
local function fit(design, level)
  return design == "board" and level > 1 and "cover" or "contain"
end

local function clamp(value, low, high)
  return math.max(low, math.min(high, value))
end

-- The coins' places, pushed apart where several entries share a map.
local function places()
  local at = {}
  for index, entry in ipairs(notebook.entries) do
    at[index] = { x = MapLeft + entry.x * MapWidth, y = MapTop + entry.y * MapHeight }
  end
  for _ = 1, 60 do
    for one = 1, #at do
      for other = one + 1, #at do
        local a, b = at[one], at[other]
        local x, y = b.x - a.x, b.y - a.y
        if x == 0 and y == 0 then
          x, y = math.cos(other), math.sin(other)
        end
        local far = math.sqrt((x / ApartAcross) ^ 2 + (y / ApartDown) ^ 2)
        if far < 1 then
          local push = (1 - far) / 2 / far
          a.x, a.y, b.x, b.y = a.x - x * push, a.y - y * push, b.x + x * push, b.y + y * push
        end
      end
    end
    for _, place in ipairs(at) do
      place.x = clamp(place.x, MapLeft + EdgeAcross, MapLeft + MapWidth - EdgeAcross)
      place.y = clamp(place.y, MapTop + EdgeDown, MapTop + MapHeight - EdgeDown - 40)
    end
  end
  return at
end

local function draw_slot(document, design, slot, entry, chosen, fresh)
  local element = document:get("slot-" .. slot)
  local level = entry.level
  element:set_class("nothing", level == 0)
  element:set_class("pencil", level == 1)
  element:set_class("shaded", level == 1 or level == 2)
  element:set_class("done", level == notebook.Done)
  element:set_class("chosen", chosen)
  element:set_class("fresh", fresh)
  local kind = entries.kind(design, level)
  local picture = document:get("picture-" .. slot)
  entries.show(picture, kind and entries.picture(entry, kind), fit(design, level))
  entries.show(document:get("was-" .. slot), nil)
  local label = level > 0 and notebook.name_of(entry) or ""
  writing.put(document, "label-" .. slot, label, LabelRooms[design])
  document:get("stamp-" .. slot):set_text(notebook.stamp)
end

function entries.draw(document, design, chosen, fresh)
  local at = design == "map" and places() or nil
  for slot = 0, notebook.Slots - 1 do
    local entry = notebook.entries[slot + 1]
    local element = document:get("slot-" .. slot)
    element:set_class("hidden", entry == nil)
    if entry ~= nil then
      draw_slot(document, design, slot, entry, slot == chosen, fresh[slot + 1] ~= nil)
      if at ~= nil then
        element:set_property("left", string.format("%.2frem", at[slot + 1].x / 20))
        element:set_property("top", string.format("%.2frem", at[slot + 1].y / 20))
      else
        element:remove_property("left")
        element:remove_property("top")
      end
    end
  end
end

function entries.choose(document, chosen)
  for slot = 0, notebook.Slots - 1 do
    document:get("slot-" .. slot):set_class("chosen", slot == chosen)
  end
end

-- What a new hint or the goal's stamp changes on the entry's own picture.
function entries.reveal(document, design, slot, entry, before)
  local was = entries.kind(design, before)
  local now = entries.kind(design, entry.level)
  if was ~= now then
    entries.show(
      document:get("was-" .. slot),
      was and entries.picture(entry, was),
      fit(design, before)
    )
    motion.fade(document:get("picture-" .. slot), 0.5, 0.9)
  end
  if entry.level == notebook.Done and design ~= "map" then
    motion.hit(document:get("stamp-" .. slot), 0.9, -4)
  end
end

entries.Art = Art
