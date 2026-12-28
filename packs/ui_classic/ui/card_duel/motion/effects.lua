-- Light, dust and numbers over the table: short pictures of the skin's sheet (.fx in motion.rcss)
-- that grow and fade where something happens.

effects = {}

local Sprites = 8
local Kinds = { "light", "burst", "ring", "dust" }
local next_sprite = 0

-- One picture at x, y: it grows from `small` to `large` of its size while it fades in for the
-- share `rise` of its time and out for the rest.
function effects.play(document, kind, at, x, y, look)
  local id = "fx-" .. next_sprite
  next_sprite = (next_sprite + 1) % Sprites
  local sprite = document:get(id)
  local rise = look.rise or 0.25
  local peak = look.small + (look.large - look.small) * ease.out(rise)
  local function dress()
    for _, name in ipairs(Kinds) do
      sprite:set_class("fx-" .. name, name == kind)
    end
    sprite:set_class("none", false)
  end
  dress()
  pose.walk(document, id, {
    at = at,
    from = { x = x, y = y, scale = look.small, opacity = 0, angle = look.angle or 0 },
    done = function()
      sprite:set_class("none", true)
    end,
  }, {
    {
      seconds = look.seconds * rise,
      ease = ease.out,
      scale = peak,
      opacity = look.strength or 1,
    },
    {
      seconds = look.seconds * (1 - rise),
      ease = ease.out,
      scale = look.large,
      opacity = 0,
      angle = (look.angle or 0) + (look.spin or 0),
    },
  })
end

-- The veil of light or shadow over a card: its strength from `from` (0) along the steps
-- { seconds, strength }.
function effects.cover(document, card, shade, at, steps, keep, from)
  local id = card .. "-cover"
  local cover = document:get(id)
  cover:set_class("shadow", shade == "shadow")
  local legs = {}
  for _, step in ipairs(steps) do
    legs[#legs + 1] = { seconds = step[1], ease = ease.sway, opacity = step[2] }
  end
  cover:set_class("lit", true)
  pose.walk(document, id, {
    at = at,
    from = { opacity = from or 0 },
    keep = keep,
    done = function()
      cover:set_class("lit", keep == true)
    end,
  }, legs)
end

function effects.uncover(document, card)
  local id = card .. "-cover"
  timeline.stop(id)
  pose.clear(document, id)
  document:get(id):set_class("lit", false)
end

-- A number that runs from one value to another.
function effects.count(document, id, at, seconds, from, to)
  if from == to then
    return
  end
  local element = document:get(id)
  local shown = nil
  timeline.add({
    key = id .. "#count",
    at = at,
    seconds = seconds,
    step = function(time)
      local value = math.floor(from + (to - from) * ease.out(time / seconds) + 0.5)
      if value ~= shown then
        shown = value
        element:set_text(tostring(value))
      end
    end,
  })
end
