-- The lamps and the two rings of a living table: how strong they shine, by themselves and when they
-- feel the duel. Their pictures hold what the light adds to the table's picture or takes from it.

living_lights = {}

local Turn = 2 * math.pi

local function smooth(from, to, value)
  local share = math.max(0, math.min(1, (value - from) / (to - from)))
  return share * share * (3 - 2 * share)
end

local function fades(age, up, lasts)
  return math.min(1, age * up) * math.exp(-age / lasts)
end

-- What each event adds to a lamp of its side.
local Lamp = {
  place = function(age)
    return 0.25 * fades(age, 5, 0.5)
  end,
  turn = function(age)
    return 0.45 * fades(age, 5, 0.9)
  end,
  hit = function(age)
    return -0.5 * math.exp(-age / 0.16)
  end,
  evolve = function(age)
    return 0.9 * fades(age, 5, 1.3)
  end,
  knockout = function(age)
    return -0.8 * math.min(1, age * 3) * math.exp(-math.max(0, age - 1.2) / 0.8)
  end,
  win = function(age)
    return 0.9 * fades(age, 5, 2.2)
  end,
}
-- What a touch leaves of a lamp's light.
local Touched = {
  out = function(age)
    return 1 - smooth(0, 0.12, age) * (1 - smooth(1.1, 1.9, age))
  end,
  blink = function(age)
    return ((age > 0.05 and age < 0.75) or (age > 0.9 and age < 1)) and 0.05 or 1
  end,
  flare = function(age)
    return 1 + 0.9 * fades(age, 8, 0.8)
  end,
}
local BothSides, OtherSide = 0.7, 0.25

local function breath(piece, kind, now)
  local time, dice = Turn * now, piece.dice
  local slow = math.sin(time / 3 + dice[1] * 3) + 0.6 * math.sin(time / 1.1 + dice[2] * 3)
  local wild = math.sin(time * 2.3 + dice[3] * 3) * math.sin(time * 3.7 + dice[1] * 3)
    + 0.6 * math.sin(time * 6.1 + dice[2] * 3)
  return math.min(1, now * 2) * (kind.breath * slow + kind.wild * wild)
end

-- How strong the lamp of a piece shines: 1 is the light of the table's picture.
function living_lights.level(piece, kind, now)
  local level = 1 + breath(piece, kind, now)
  local side = piece.row.side
  for _, event in ipairs(living_events.all()) do
    local age = now - event.at
    local mine = side == event.who
    if event.lamp and event.lamp == piece.lamp then
      level = level * Touched[kind.touch](age)
    elseif Lamp[event.kind] then
      local share = side == "both" and BothSides or mine and 1 or OtherSide
      level = level + share * Lamp[event.kind](age)
    end
    if kind.snuffed and event.kind == "knockout" and mine then
      local late = age - 0.18 * (piece.lamp % 3)
      level = level * (1 - smooth(0, 0.1, late) * (1 - smooth(1.7, 2.3, late)))
    end
  end
  return math.max(0, level)
end

-- A lamp has two pictures: what it adds when it shines stronger than in the table's picture, and
-- what it takes away when it goes out.
function living_lights.lamp(piece, kind, now)
  local level = living_lights.level(piece, kind, now)
  living_pieces.put(piece, { opacity = piece.row.up and level - 1 or 1 - level })
end

-- How far apart two angles are.
local function apart(one, other)
  return math.abs((one - other + math.pi) % Turn - math.pi)
end

-- What each event does to a ring: the light that runs along it, as the angle from its top where it
-- is now and how strong, and the light of the whole of it.
local Ring = {
  place = function(age, mine)
    return mine and age < 1.2 and 1 or 0, 4.2 * age, 0
  end,
  draw = function(age, mine)
    return mine and age < 1 and 0.5 or 0, math.pi - 3.4 * age, 0
  end,
  turn = function(age, mine)
    local all = (mine and 0.5 or -0.25) * fades(age, 5, 0.8)
    return mine and age < 1.6 and 1.1 or 0, math.pi - 2.6 * age, all
  end,
  hit = function(age, mine)
    return 0, 0, (mine and 0.9 or 0.15) * fades(age, 14, 0.22)
  end,
  evolve = function(age, mine)
    if not mine then
      return 0, 0, 0
    end
    return 0.8 * math.exp(-age / 1.2), (age * 5) % Turn, 1.2 * fades(age, 9, 0.9)
  end,
  knockout = function(age, mine)
    local all = -0.55 * math.min(1, age * 4) * math.exp(-math.max(0, age - 1) / 0.7)
    return 0, 0, mine and all or 0
  end,
  win = function(age, mine)
    if mine then
      return 0, 0, 1.2 * fades(age, 6, 2.2) * (0.6 + 0.4 * math.cos(age * 7))
    end
    return 0, 0, -0.5 * math.min(1, age * 3) * math.exp(-math.max(0, age - 2) / 1.5)
  end,
}

-- The light of a ring at an angle over that of the table's picture, below 0 when it is dimmer.
local function ring_level(who, angle, now)
  local from_top = apart(angle, math.pi / 2)
  local way = who == "you" and -1 or 1
  local walks = math.max(0, math.cos(angle - way * Turn * now / 6)) ^ 10
  local runs, all = math.min(1, now * 2) * 0.34 * walks, 0
  for _, event in ipairs(living_events.all()) do
    if Ring[event.kind] then
      local strength, at, whole = Ring[event.kind](now - event.at, event.who == who)
      runs = runs + strength * math.exp(-((from_top - at) / 0.5) ^ 2)
      all = all + whole
    end
  end
  return runs, all
end

-- The rings' pictures hold this much of their light.
local ArcLight, RingShade = 1.6, 0.6

-- A piece of a ring, one of the twelve that light up one after another.
function living_lights.arc(piece, _, now)
  local runs, all = ring_level(piece.row.side, piece.row.angle, now)
  living_pieces.put(piece, { opacity = (runs + math.max(0, all)) / ArcLight })
end

-- The shade over a whole ring.
function living_lights.shade(piece, _, now)
  local _, all = ring_level(piece.row.side, 0, now)
  living_pieces.put(piece, { opacity = -all / RingShade })
end

-- How fast mist, water and wheels go: what happens hurries them.
local Hurry = { place = 1.5, turn = 1, hit = 4, evolve = 4, win = 5, knockout = -0.8 }

function living_lights.pace(now)
  local pace = 1
  for _, event in ipairs(living_events.all()) do
    pace = pace + (Hurry[event.kind] or 0) * math.exp(-(now - event.at) / 0.8)
  end
  return math.max(0.2, pace)
end

-- Mist, water or wheels: a few moments of them that fade into each other.
function living_lights.veil(piece, kind, now, scene)
  local turn = scene.flow / kind.seconds
  local shows, share = math.floor(turn) % scene.veils, turn % 1
  local seen = 0
  if piece.row.frame == shows then
    seen = 1 - share
  elseif piece.row.frame == (shows + 1) % scene.veils then
    seen = share
  end
  living_pieces.put(piece, { opacity = seen * smooth(0, 2, now) })
end
