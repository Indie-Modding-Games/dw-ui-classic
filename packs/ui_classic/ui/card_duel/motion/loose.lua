-- Copies of the cards that leave their place (thrown away, knocked out, turned into another): the
-- table already shows what comes after them.

loose = {}

local Copies = 10
local Home = { x = 0, y = 0, width = 100 }
local used = {}

-- A free copy with a face and its duellist's back, or nil when all of them fly.
function loose.take(document, face, back)
  for copy = 0, Copies - 1 do
    local id = "loose-" .. copy
    if not used[id] then
      used[id] = true
      card_face.set_back(card_face.show(document, id, face), back)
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
function loose.over(place)
  return places.pose(place, Home)
end
