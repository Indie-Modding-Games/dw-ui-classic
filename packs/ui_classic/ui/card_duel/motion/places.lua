-- Where the cards lie on the 1280x720 table, as structure.rcss puts them: the middle of each
-- place in dp and the width of a card there. A card is 1.36 times as high as it is wide.

places = {}

local CardShape = 1.36
local Corners = {
  you = {
    deck = { 30.7, 564, 88 },
    discard = { 130.7, 572, 88 },
    field = { 431.3, 221, 164 },
    support = { 416, 456, 86 },
    points = { 269.3, 437.3, 88 },
  },
  rival = {
    deck = { 1026.7, 24, 74.7 },
    discard = { 1117.3, 24, 74.7 },
    field = { 684.7, 221, 164 },
    support = { 772, 80, 86 },
    points = { 890.7, 110.7, 78.7 },
  },
}
-- The three points cards that show, over their place.
local PointsFan = {
  you = { [0] = { 0, 5, -5 }, { 22.7, 0, 0 }, { 45.3, 5, 5 } },
  rival = { [0] = { 0, 0, 3 }, { 24, 5, 6 }, { 48, 10, 9 } },
}

local PileLayers = 10
local CardsPerLayer = 3
-- What each layer moves by: the rival's pile has less room above it.
local LayerShift = { you = { x = -1, y = -3.4 }, rival = { x = -0.6, y = -2 } }

local function middle(left, top, width, angle)
  local x, y = left + width / 2, top + width * CardShape / 2
  return { x = x, y = y, width = width, angle = angle or 0 }
end

function places.of(who, zone)
  local corner = Corners[who][zone]
  return middle(corner[1], corner[2], corner[3])
end

-- The layers under the top card of a pile of `count`, and what they move it by.
function places.layers(who, count)
  local layers = math.max(0, math.min(PileLayers, math.ceil((count - 1) / CardsPerLayer)))
  return layers, layers * LayerShift[who].x, layers * LayerShift[who].y
end

-- The top of a side's deck or discard with `count` cards.
function places.top(who, pile, count)
  local top = places.of(who, pile)
  local _, x, y = places.layers(who, count)
  top.x, top.y = top.x + x, top.y + y
  return top
end

function places.points(who, place)
  local corner, fan = Corners[who].points, PointsFan[who][place]
  return middle(corner[1] + fan[1], corner[2] + fan[2], corner[3], fan[3])
end

-- The pose that draws a card of the place `home` over the place `at`.
function places.pose(at, home)
  return {
    x = at.x - home.x,
    y = at.y - home.y,
    scale = at.width / home.width,
    angle = at.angle,
  }
end
