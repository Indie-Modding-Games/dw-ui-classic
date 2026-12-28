-- The drawings that stand in for the disc's small pictures (docs/en/editing-screens.md, "Icons").
-- A skin chooses them per screen with the layout option `icons`: smooth ones (without the option),
-- `pixel` art, or the disc's own (`original`). A picture is named by its source and its rectangle.

disc_art = {}

local Items = "/texture/etcdat/item?"
local Medals = "/texture/etcdat/sboy?palette=15"
local Ribbon = "240 176 15 24"
local Shadow = "240 200 15 24"
local Eggs = "/texture/etcdat/tama?palette="
local Lives = "/texture/etchi/life"
local Slots = "/map/trai00/texture4/001?palette=3"
local Faces = "/map/gcan11/texture4/000?palette=0"
local Curling = "/map/frzl17/texture4/000?palette="

-- Where each picture is in the sheet `pictures`, in pixels of the disc: x, y and side.
local cells = {
  [Eggs .. "4 96 0 32 32"] = { 0, 0, 32 },
  [Eggs .. "5 160 0 32 32"] = { 32, 0, 32 },
  [Eggs .. "6 192 0 32 32"] = { 64, 0, 32 },
  [Eggs .. "7 128 0 32 32"] = { 96, 0, 32 },
  [Lives .. " 0 0 24 24"] = { 128, 0, 24 },
  [Lives .. " 24 0 24 24"] = { 152, 0, 24 },
  [Curling .. "8 0 40 24 24"] = { 160, 80, 24 },
  [Curling .. "7 48 24 16 16"] = { 184, 80, 16 },
  [Curling .. "3 48 24 16 16"] = { 200, 80, 16 },
}
for symbol = 0, 6 do
  cells[string.format("%s %d 216 32 32", Slots, symbol * 32)] = { symbol * 32, 48, 32 }
end
for face = 0, 4 do
  cells[string.format("%s %d 0 32 32", Faces, face * 32)] = { face * 32, 80, 32 }
end

-- `scale` is the pixels of a sheet per pixel of the disc; `items` keeps the cells of the disc's.
local smooth = {
  scale = 6,
  items = "/ui/icons/items",
  pictures = "/ui/icons/pictures",
  own_egg = "96 0 192 192",
  medals = {
    [Ribbon] = { "/ui/icons/medal", "" },
    [Shadow] = { "/ui/icons/medal_locked", "" },
  },
}

local pixel = {
  scale = 3,
  items = "/ui/skins/pixel/assets/items?palette=0",
  pictures = "/ui/skins/pixel/assets/pictures?palette=0",
  own_egg = "0 96 96 96",
  medals = {
    [Ribbon] = { "/ui/skins/pixel/assets/icons?palette=0", "57 144 30 48" },
    [Shadow] = { "/ui/skins/pixel/assets/icons?palette=0", "105 144 30 48" },
  },
}

local function scaled(x, y, side, scale)
  return string.format("%d %d %d %d", x * scale, y * scale, side * scale, side * scale)
end

-- The drawings the skin asks for (`icons` in its layout), or nil when it, or the player's style
-- (`item_art`, or the `style` asked for), keeps the disc's.
local function drawings(style)
  local icons = ui.layout("icons")
  if icons == "original" or (style or ui.setting("item_art")) == "classic" then
    return nil
  end
  return icons == "pixel" and pixel or smooth
end

-- The image and the rectangle to draw for a picture of the disc, in the player's style or in
-- `style`.
function disc_art.of(source, rect, style)
  local set = drawings(style)
  if set == nil then
    return source, rect
  end
  if source:sub(1, #Items) == Items then
    local x, y = rect:match("^(%d+) (%d+)")
    if x ~= nil then
      return set.items, scaled(x, y, 16, set.scale)
    end
  end
  if source == Medals and set.medals[rect] ~= nil then
    return set.medals[rect][1], set.medals[rect][2]
  end
  local cell = cells[source .. " " .. rect]
  if cell ~= nil then
    return set.pictures, scaled(cell[1], cell[2], cell[3], set.scale)
  end
  return source, rect
end

-- Shows a picture of the disc in an image, or the drawing that stands in for it.
function disc_art.set(image, source, rect, style)
  local own, own_rect = disc_art.of(source, rect, style)
  image:set_attribute("src", own)
  image:set_attribute("rect", own_rect)
end

-- An egg's own icon: a sheet with the disc's look, pixel art and a smooth drawing.
function disc_art.set_egg(image, sheet)
  local set = drawings()
  image:set_attribute("src", sheet)
  image:set_attribute("rect", set == nil and "0 0 96 96" or set.own_egg)
end

-- The ribbons of a grid of medals, and the shadow over each one not won.
function disc_art.medals(document, count)
  for cell = 0, count - 1 do
    disc_art.set(document:get("medal-ribbon-" .. cell), Medals, Ribbon)
    disc_art.set(document:get("medal-shadow-" .. cell), Medals, Shadow)
  end
end

function disc_art.medal(image)
  disc_art.set(image, Medals, Ribbon)
end
