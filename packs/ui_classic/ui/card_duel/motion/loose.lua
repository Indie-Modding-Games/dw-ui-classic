-- Copies of the cards that leave their place (thrown away, knocked out, turned into another): the
-- table already shows what comes after them.

loose = {}

local Copies = 10
local FieldWidth = places.of("you", "field").width
local used = {}

-- A free copy with a face and its duellist's back, drawn in the size of the place it leaves so its
-- letters are the same ones, or nil when all of them fly. Without a face it may only show its back.
function loose.take(document, face, back, from)
  for copy = 0, Copies - 1 do
    local id = "loose-" .. copy
    if not used[id] then
      used[id] = { x = 0, y = 0, width = from.width }
      local card = face and card_face.show(document, id, face) or document:get(id)
      card:set_class("none", false)
      card_face.set_back(card, back)
      card:set_property("font-size", string.format("%.2fdp", from.width / 10))
      card:set_class("of-field", from.width == FieldWidth)
      return id
    end
  end
end

function loose.give_back(document, id)
  used[id] = nil
  effects.uncover(document, id)
  pose.clear(document, id)
  document:get(id):set_class("none", true)
end

function loose.give_all_back(document)
  for id in pairs(used) do
    timeline.stop(id)
    loose.give_back(document, id)
  end
end

-- The pose that draws a copy over a place of the table.
function loose.over(id, place)
  return places.pose(place, used[id])
end
