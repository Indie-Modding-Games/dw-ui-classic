-- The small things in the air of a living table: flames, dust, leaves, puffs of mist. An air of the
-- scene says how many leave at each event and how they go; each one is a picture of the atlas.

living_specks = {}

local Slots = 72
local RingEdge, PileEdge, FingerEdge = 140, 88, 10
local Dp = 1280 / 1920
local free, flying, waiting, due = {}, {}, {}, {}
local dice = 1
local turn = 0

-- The same table always answers the same way: a picture of it can be compared with another.
local function random(low, high)
  dice = (dice * 48271) % 2147483647
  return low + (high - low) * dice / 2147483647
end

local function one_of(list)
  return list[math.min(#list, math.floor(random(1, #list + 1)))]
end

-- An air's number for an event: the same for all, or one each and `other`.
local function for_event(value, kind, otherwise)
  if type(value) == "table" then
    return value[kind] or value.other or otherwise
  end
  return value or otherwise
end

-- An air's picture or colour: one, one a side, or any of a list.
local function for_side(value, who)
  if type(value) ~= "table" then
    return value
  end
  return value[who] or one_of(value)
end

function living_specks.clear(document)
  free, flying, waiting, due = {}, {}, {}, {}
  dice = 1
  for slot = 0, Slots - 1 do
    local element = document:get("speck-" .. slot)
    element:set_class("none", true)
    free[#free + 1] = { element = element, x = 0, y = 0 }
  end
end

local function launch(scene, speck, now)
  local slot = table.remove(free, 1)
  if not slot then
    return
  end
  if slot.row ~= speck.row then
    slot.row = speck.row
    living_pieces.dress(slot.element, scene, speck.row)
  end
  slot.element:set_property("image-color", speck.colour or "#ffffff")
  slot.hidden = true
  speck.slot, speck.begins = slot, now
  flying[#flying + 1] = speck
end

-- A wave starts as wide as what it leaves and runs outwards.
local function add(air, scene, who, at, goes)
  local row = scene.specks[for_side(air.picture, who)]
  goes.air, goes.at, goes.row = air, at, row
  goes.colour = for_side(air.colour, who)
  goes.life = random(air.life[1], air.life[2])
  local size = air.speed and 2 * goes.edge or random(air.size[1], air.size[2])
  goes.size = size / (row[4] * Dp)
  goes.spreads = air.speed and 2 * air.speed / (row[4] * Dp)
    or goes.size * (air.grow or 0) / goes.life
  goes.edge = air.speed and 0 or goes.edge
  goes.turn = random(0, 360)
  waiting[#waiting + 1] = goes
end

function living_specks.answer(scene, event)
  local kind, x, y, edge = event.kind, event.x, event.y, RingEdge
  if kind == "draw" or kind == "shuffle" then
    edge = PileEdge
  elseif kind == "touch" then
    edge = FingerEdge
  elseif kind == "hit" then
    local ring = places.of(event.who, "field")
    x, y = ring.x, ring.y
  end
  for _, air in ipairs(scene.airs) do
    local count = for_event(air.count, kind, 0)
    for one = 1, count do
      local late = air.apart and (one - 1) * air.apart or random(0, for_event(air.late, kind, 0.12))
      add(air, scene, event.who, event.at + late, {
        x = x,
        y = y,
        edge = edge,
        way = 2 * math.pi * (one + random(-0.3, 0.3)) / count,
        reach = air.speed and 0 or for_event(air.reach, kind, 28) * random(0.75, 1.25),
        wind = for_event(air.wind, kind, 0),
      })
    end
  end
end

-- What the table gives off by itself: one every so many seconds, at one of its points or anywhere.
local function idle(scene, now)
  for _, air in ipairs(scene.airs) do
    local own = air.idle
    while own and (due[air] or 0) <= now do
      due[air] = (due[air] or now) + own.every
      local x, y = random(0, 1280), random(0, 720)
      if own.at then
        local point = one_of(own.at)
        x, y = point[1] + random(-own.wide, own.wide), point[2] + random(-own.wide, own.wide) / 2
      end
      add(air, scene, x < 640 and "you" or "rival", now, {
        x = x,
        y = y,
        edge = 0,
        way = random(0, 2 * math.pi),
        reach = own.reach or 0,
        wind = 0,
      })
    end
  end
end

local function smooth(from, to, value)
  local share = math.max(0, math.min(1, (value - from) / (to - from)))
  return share * share * (3 - 2 * share)
end

local function draw(speck, age)
  local air = speck.air
  local way = speck.way + speck.wind * age
  local far = speck.edge + speck.reach * (1 - math.exp(-(air.hurry or 2.4) * age))
  local sway = (air.sway or 0) * math.sin(age * 3 + speck.turn)
  local size = speck.size + speck.spreads * age
  living_pieces.put(speck.slot, {
    x = speck.x + math.cos(way) * far + sway + (air.drift or 0) * age,
    y = speck.y + math.sin(way) * far - (air.rise or 0) * age + (air.fall or 0) * age * age / 2,
    angle = air.upright and 0 or speck.turn + (air.roll or 0) * age,
    wide = size,
    high = size,
    opacity = math.min(1, age * 7)
      * smooth(speck.life, speck.life * 0.45, age)
      * (air.strength or 1),
  })
end

-- They move every second time, but for the waves, which run.
function living_specks.tick(scene, now)
  turn = 1 - turn
  idle(scene, now)
  for place = #waiting, 1, -1 do
    if waiting[place].at <= now then
      launch(scene, table.remove(waiting, place), now)
    end
  end
  for place = #flying, 1, -1 do
    local speck = flying[place]
    local age = now - speck.begins
    if age < speck.life then
      if speck.air.speed or (place + turn) % 2 == 0 then
        draw(speck, age)
      end
    else
      speck.slot.element:set_class("none", true)
      free[#free + 1] = speck.slot
      table.remove(flying, place)
    end
  end
end
