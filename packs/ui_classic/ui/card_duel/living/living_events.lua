-- What happens in the duel, as the table's things feel it: it starts at a point, runs outwards and
-- gets weaker, so what is far away moves later and less.

living_events = {}

-- Where it starts, how strong it is, how far it reaches (dp) and how fast it runs (dp a second).
local Kinds = {
  place = { from = "field", strength = 0.55, reach = 420, speed = 1100 },
  draw = { from = "deck", strength = 0.5, reach = 300, speed = 700 },
  shuffle = { from = "deck", strength = 0.4, reach = 320, speed = 700, pushes = 3 },
  turn = { from = "field", strength = 0.3, reach = 1500, speed = 800 },
  hit = { from = "middle", strength = 1, reach = 1100, speed = 1700, sided = true },
  evolve = { from = "field", strength = 1.3, reach = 1100, speed = 900, sided = true },
  knockout = { from = "field", strength = 1, reach = 700, speed = 900, sided = true },
  win = { from = "field", strength = 1.3, reach = 1600, speed = 800, sided = true },
  touch = { from = "finger", strength = 1.2, reach = 85, speed = 500 },
}
local Middle = { x = 640, y = 330 }
local PushesApart = 0.2
local OtherSide = 0.4
local Lasts = 9
local Moves = 2
local Over = 5.5
local live = {}

function living_events.clear()
  live = {}
end

-- Adds one at the time `now`; `touched` says where a finger was and on which piece or lamp.
function living_events.add(kind, who, now, touched)
  local from = Kinds[kind].from
  local spot = touched
  if from == "middle" then
    spot = Middle
  elseif from ~= "finger" then
    spot = places.of(who, from)
  end
  local event = { kind = kind, who = who, at = now, x = spot.x, y = spot.y, felt = {} }
  event.piece = touched and touched.piece
  event.lamp = touched and touched.lamp
  live[#live + 1] = event
  return event
end

function living_events.forget(now)
  while live[1] and now - live[1].at > Lasts do
    table.remove(live, 1)
  end
end

function living_events.all()
  return live
end

local function felt_by(event, piece)
  local of = Kinds[event.kind]
  local dx, dy = piece.x - event.x, piece.y - event.y
  local far = math.sqrt(dx * dx + dy * dy) + 0.001
  local own = 1
  if of.sided then
    own = (piece.x < Middle.x) == (event.who == "you") and 1 or OtherSide
  end
  local reach = event.kind == "touch" and piece.feels or of.reach
  return {
    late = far / of.speed,
    strength = of.strength * own * math.max(0, math.min(1, 1.2 - far / reach)),
    dx = dx / far,
    dy = dy / far,
    pushes = of.pushes or 1,
  }
end

-- Calls `each(event, age, strength, dx, dy)` for every push a piece feels now. When it is over the
-- piece keeps what it was sent on for good: `keeps(event, strength)` says how much. A piece that
-- nothing pushes is calm.
function living_events.feel(piece, now, each, keeps)
  piece.calm = true
  for _, event in ipairs(live) do
    local felt = event.felt[piece]
    if felt == nil then
      felt = felt_by(event, piece)
      event.felt[piece] = felt
    end
    if felt.strength > 0.01 then
      local first = now - event.at - felt.late
      for push = 0, felt.pushes - 1 do
        local age = first - push * PushesApart
        if age > 0 then
          each(event, age, felt.strength, felt.dx, felt.dy)
          piece.calm = piece.calm and age > Moves
        end
      end
      if first > Over then
        if keeps then
          piece.kept = (piece.kept or 0) + felt.pushes * keeps(event, felt.strength)
        end
        felt.strength = 0
      end
    end
  end
end
