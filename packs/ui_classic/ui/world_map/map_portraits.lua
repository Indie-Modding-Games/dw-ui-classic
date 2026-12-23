-- The portraits of the partners on the world map: the evolution chart's icons (player.chart.*), in
-- each skin's drawing, or the first letter of the player's name when the species has none.

map_portraits = {}

local bases = {}
local listed = -1

local function base_of(species)
  local count = map_text.whole("player.chart.count")
  if count ~= listed then
    listed = count
    bases = {}
    for i = 0, count - 1 do
      local base = "player.chart." .. i .. "."
      bases[ui.setting(base .. "id") or ""] = base
    end
  end
  return species ~= "" and bases[species] or nil
end

-- Draws the species in the image and says whether there was a portrait to draw.
function map_portraits.draw(document, id, species)
  local base = base_of(species or "")
  local image = map_text.show(document, id, base ~= nil)
  if base ~= nil then
    image:set_attribute("src", "/" .. ui.setting(base .. "source"))
    image:set_attribute(
      "rect",
      string.format("%d %d 16 16", map_text.whole(base .. "u"), map_text.whole(base .. "v"))
    )
  end
  return base ~= nil
end

function map_portraits.first_letter(name)
  return string.match(name, utf8.charpattern) or ""
end
