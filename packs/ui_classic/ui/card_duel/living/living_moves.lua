-- How each kind of piece of a living table moves: by itself, and when it feels the duel or the
-- finger. A move gets the piece, its kind's numbers and the table's time, which starts at 0 with
-- everything where the picture has it.

living_moves = {
  lamp = living_lights.lamp,
  arc = living_lights.arc,
  shade = living_lights.shade,
  veil = living_lights.veil,
}

local Turn = 2 * math.pi

local function swing(size, phase)
  return size and size * math.sin(phase) or 0
end

local function starts(now)
  return math.min(1, now * 2)
end

-- A push that shakes a thing and dies away.
local function shake(age, speed, lasts)
  return math.exp(-age / lasts) * math.sin(speed * age)
end

local function rise(age, up, lasts)
  return math.min(1, age / up) * math.exp(-age / lasts)
end

local function smooth(from, to, value)
  local share = math.max(0, math.min(1, (value - from) / (to - from)))
  return share * share * (3 - 2 * share)
end

local function hop(age, high)
  return age > 0 and age < 1 and -high * 4 * age * (1 - age) or 0
end

-- What grows, hangs, floats or lies there: it turns about its root and drifts round its place. A
-- push turns it, sends it away, bends it, squashes it or makes it jump. A kind has only the
-- numbers it needs.
function living_moves.sway(piece, kind, now)
  local begun, dice = starts(now), piece.dice
  local phase = Turn * now / (kind.period or 4)
    + (kind.wave and -piece.x / kind.wave or dice[1] * 3)
  local angle = begun * swing(kind.turn, phase)
  local x = begun * swing(kind.x, phase * 0.8 + dice[2] * 3)
  local y = begun * swing(kind.y, phase * 1.2 + dice[3] * 3)
  local lean, squash = 0, begun * swing(kind.breath, phase * 1.1)
  if kind.spin then
    angle = angle + kind.spin * (now - 1 + math.exp(-now))
  end
  angle = angle + (piece.kept or 0)
  living_events.feel(piece, now, function(_, age, strength, dx, dy)
    local pulse = strength * shake(age, kind.speed or 9, 0.5)
    local away = strength * rise(age, 0.12, 0.7)
    angle = angle + pulse * (kind.kick or 0) * (dice[2] < 0 and -1 or 1)
    if kind.whirl then
      angle = angle + strength * kind.whirl * (1 - math.exp(-age / 0.9))
    end
    x = x + dx * away * (kind.push or 0)
    y = y + dy * away * (kind.push or 0) + hop(age / 0.42, strength * (kind.jump or 0))
    lean = lean - dx * away * (kind.bend or 0)
    squash = squash + pulse * (kind.squash or 0)
  end, kind.whirl and function(_, strength)
    return strength * kind.whirl
  end)
  local dim = 0
  if kind.blink then
    dim = begun * kind.blink * math.max(0, math.sin(Turn * now / 2.7 + dice[3] * 6)) ^ 2
  end
  living_pieces.put(piece, {
    x = x,
    y = y,
    angle = angle,
    lean = lean,
    wide = 1 - squash / 2,
    high = 1 + squash,
    opacity = 1 - dim,
  })
end

-- A tongue of fire: it stretches and leans, and follows the light of its lamp.
function living_moves.flame(piece, kind, now)
  local dice, time = piece.dice, Turn * now
  local level = living_lights.level(piece, kind, now)
  local wild = math.sin(time * 1.9 + dice[1] * 9) + 0.7 * math.sin(time * 3.3 + dice[2] * 9)
  local high = (1 + starts(now) * kind.wild_height * wild)
    * (1 + 0.55 * math.max(-1, math.min(1.3, level - 1)))
  living_pieces.put(piece, {
    lean = starts(now) * kind.lean * math.sin(time * 1.3 + dice[3] * 5),
    wide = 1 + (1 - high) * 0.25,
    high = high,
    opacity = smooth(0.05, 0.35, level),
  })
end

-- Cloth that hangs from its top: its foot swings sideways.
function living_moves.flag(piece, kind, now)
  local tip = starts(now) * kind.tip
  living_events.feel(piece, now, function(_, age, strength)
    tip = tip + kind.kick * strength * rise(age, 0.12, 1)
  end)
  local phase = Turn * now / kind.period + piece.dice[1] * 5
  living_pieces.put(piece, {
    lean = math.deg(math.atan(tip * math.sin(phase) / kind.height)),
    high = 1 - 0.006 * tip * (1 - math.cos(phase)),
  })
end

-- Flies a loop that starts and ends where the picture has it, nose first. What frightens it hurries
-- it and pushes it away.
local Fright = { hit = 1.3, win = 1.4, evolve = 1.1, touch = 1.5, knockout = 0.4 }
local OtherFright = 0.25
local Sent = 2.4

function living_moves.fly(piece, kind, now)
  local row = piece.row
  local flown = math.max(0, now - 0.3 - (0.25 * row.number) % 1.1)
  local phase = Turn * (flown - 1.2 * (1 - math.exp(-flown / 1.2))) / row.period + (piece.kept or 0)
  local hurry, x, y = 0, 0, 0
  living_events.feel(piece, now, function(event, age, strength, dx, dy)
    local fright = strength * (Fright[event.kind] or OtherFright)
    phase = phase + fright * Sent * (1 - math.exp(-age / 0.9))
    hurry = hurry + fright * rise(age, 0.1, 0.9)
    local away = fright * kind.push * rise(age, 0.35, 0.8)
    x, y = x + dx * away, y + dy * away
  end, function(event, strength)
    return strength * (Fright[event.kind] or OtherFright) * Sent
  end)
  hurry = math.min(1, hurry)
  local nose_x, nose_y = math.cos(row.head), -math.sin(row.head)
  local ahead, aside = math.sin(phase), (1 - math.cos(phase)) * 0.8 * row.way
  piece.away_x = x + row.radius * (ahead * nose_x + aside * nose_y)
  piece.away_y = y + row.radius * (ahead * nose_y - aside * nose_x)
  local beat = Turn * now * (kind.beats + 0.25 * piece.dice[2])
  local wings = starts(now) * (0.5 + 0.5 * hurry) * (1 - math.cos(beat))
  local lies = 90 - math.deg(row.head)
  local size = 1 + 0.06 * hurry
  living_pieces.put(piece, {
    x = piece.away_x,
    y = piece.away_y,
    angle = math.deg(-row.way * phase) - lies,
    wide = size * (1 - kind.flap * wings),
    high = size * (1 + 0.05 * wings),
    first = lies,
  })
end

-- The shadow of a piece that leaves its place.
function living_moves.follow(piece, _, _, scene)
  local leader = scene.leaders[piece.row.of .. piece.row.number]
  living_pieces.put(piece, { x = leader.away_x, y = leader.away_y })
end

local function lands(age, lasts)
  return age > 0 and 0.03 * shake(age, 18, lasts) or 0
end

local Hops = { evolve = 1, win = 3 }

-- One of the two that watch the duel: it breathes, steps back when its side is hit, hops when it
-- evolves or wins and sinks with its fallen card.
function living_moves.figure(piece, _, now)
  local out = piece.row.side == "you" and -1 or 1
  local x, y = 0, 0
  local squash = -0.0035 * starts(now) * (1 - math.cos(Turn * now / 3 + (out + 1) * 0.9))
  for _, event in ipairs(living_events.all()) do
    local age, mine = now - event.at, event.who == piece.row.side
    if event.kind == "hit" then
      x = x + out * (mine and 6 or -5) * math.max(0, shake(age, 9, 0.16))
      squash = squash + (mine and 0.035 or 0.012) * shake(age, 11, 0.22)
    elseif event.kind == "knockout" and mine then
      squash = squash + 0.05 * smooth(0, 0.25, age) * (1 - smooth(1.4, 2.2, age))
    elseif Hops[event.kind] and mine then
      for jump = 0, Hops[event.kind] - 1 do
        y = y + hop((age - 0.1 - jump * 0.42) / 0.36, 9)
        squash = squash + lands(age - 0.46 - jump * 0.42, 0.12)
      end
    elseif event.piece == piece then
      y = y + hop(age / 0.34, 8)
      squash = squash + lands(age - 0.34, 0.13)
    end
  end
  living_pieces.put(piece, { x = x, y = y, wide = 1 + squash / 2, high = 1 - squash })
end
