-- The movements of the creatures on the field: turning into another, striking, falling and getting
-- up again. A knocked out card stays on the discard as a copy until the next board shows it there.

battle_motion = {}

local Contact = { x = 640, y = 330 }
local Clash = { back = 0.16, lunge = 0.15, home = 0.42, reach = 96 }
local LifeWidth = 158.7
local Evolve = { gathers = 0.34, turns = 0.2, opens = 0.24, lands = 0.2 }
local FallenShade = 0.6

local function hide(document, id, on)
  document:get(id):set_class("gone", on)
end

function battle_motion.reset(document)
  for _, who in ipairs({ "you", "rival" }) do
    for _, part in ipairs({ "-active", "-life", "-below-0", "-below-1" }) do
      hide(document, who .. part, false)
    end
    effects.uncover(document, who .. "-active")
  end
end

function battle_motion.evolve(document, before, now, who)
  local spot = places.of(who, "field")
  local id = who .. "-active"
  local turned = Evolve.gathers + Evolve.turns
  local old = before[who].active and loose.take(document, before[who].active, now[who].back, spot)
  effects.play(document, "light", 0, spot.x, spot.y, {
    seconds = turned + Evolve.opens + 0.5,
    rise = 0.45,
    small = 0.5,
    large = 1.9,
    spin = 24,
  })
  if old then
    local over = loose.over(old, spot)
    effects.cover(document, old, "light", 0.06, { { turned - 0.06, 0.95 } })
    pose.walk(document, old, {
      from = over,
      blocks = true,
      done = function()
        loose.give_back(document, old)
      end,
    }, {
      { seconds = Evolve.gathers, ease = ease.both, y = over.y - 12, scale = over.scale * 1.04 },
      { seconds = Evolve.turns, ease = ease.into, turn = 89 },
    })
  end
  effects.cover(document, id, "light", turned, { { 0.01, 0.95 }, { Evolve.opens + 0.3, 0 } })
  effects.play(document, "ring", turned + 0.06, spot.x, spot.y, {
    seconds = 0.6,
    small = 0.5,
    large = 1.8,
  })
  pose.walk(document, id, {
    from = { turn = -89, y = -12, scale = 1.04, opacity = 0 },
    at = turned,
    blocks = true,
  }, {
    { seconds = 0.01, opacity = 1 },
    { seconds = Evolve.opens, ease = ease.out, turn = 0 },
    { seconds = Evolve.lands, ease = ease.both, y = 0, scale = 1 },
  })
  for place = 0, 1 do
    local below = who .. "-below-" .. place
    pose.walk(document, below, {
      from = { x = who == "you" and 5 or -5, y = -4, opacity = 0 },
      at = turned + Evolve.opens,
    }, { { seconds = 0.3, ease = ease.out, x = 0, y = 0, opacity = 1 } })
  end
end

-- The life goes down to what is left; the light part shows a moment longer what was lost.
local function drain(document, who, side, at)
  local full = math.max(1, side.hp_full)
  local left = math.min(1, side.hp / full)
  local before = math.min(1, left + side.hp_lost / full)
  local bar, lost = document:get(who .. "-life-left"), document:get(who .. "-life-lost")
  local function slide(element, name, from, seconds, wait)
    timeline.add({
      key = who .. name,
      at = at + wait,
      seconds = seconds,
      step = function(time)
        local share = from + (left - from) * ease.both(time / seconds)
        element:set_property("width", string.format("%.1fdp", LifeWidth * share))
      end,
    })
  end
  slide(bar, "#life", before, 0.45, 0)
  slide(lost, "#lost", before, 0.5, 0.35)
  effects.count(document, who .. "-active-hp", at, 0.45, side.hp + side.hp_lost, side.hp)
end

local function show_damage(document, who, at)
  pose.walk(document, who .. "-damage", {
    from = { scale = 0.4, y = 24, opacity = 0 },
    at = at,
    keep = true,
  }, {
    { seconds = 0.2, ease = ease.settle, scale = 1.06, y = 0, opacity = 1 },
    { seconds = 0.18, ease = ease.both, scale = 1, y = -6 },
  })
end

local function shake(document, who, away, at)
  local id = who .. "-active"
  pose.walk(document, id, { at = at, blocks = true }, {
    { seconds = 0.07, ease = ease.out, x = 24 * away, angle = 4 * away },
    { seconds = 0.11, ease = ease.sway, x = -9 * away, angle = -2 * away },
    { seconds = 0.11, ease = ease.sway, x = 5 * away, angle = 1 * away },
    { seconds = 0.14, ease = ease.sway, x = 0, angle = 0 },
  })
  effects.cover(document, id, "light", at, { { 0.04, 0.6 }, { 0.22, 0 } })
end

function battle_motion.strike(document, now, who, at)
  local struck = who == "you" and "rival" or "you"
  local towards = who == "you" and 1 or -1
  local hit = at + Clash.back + Clash.lunge
  local fighter = document:get(who .. "-fighter")
  fighter:set_class("flying", true)
  pose.walk(document, who .. "-active", {
    at = at,
    blocks = true,
    done = function()
      fighter:set_class("flying", false)
    end,
  }, {
    { seconds = Clash.back, ease = ease.out, x = -16 * towards, angle = -2.5 * towards },
    {
      seconds = Clash.lunge,
      ease = ease.into,
      x = Clash.reach * towards,
      y = -8,
      angle = 5 * towards,
    },
    { seconds = Clash.home, ease = ease.both, x = 0, y = 0, angle = 0 },
  })
  if now[struck].hp_lost <= 0 then
    return
  end
  effects.play(document, "burst", hit - 0.02, Contact.x + 46 * towards, Contact.y, {
    seconds = 0.42,
    rise = 0.2,
    small = 0.35,
    large = 1.35,
    angle = 12 * towards,
    spin = 10 * towards,
  })
  effects.play(document, "ring", hit, Contact.x + 46 * towards, Contact.y, {
    seconds = 0.5,
    small = 0.3,
    large = 1.6,
    strength = 0.8,
  })
  shake(document, struck, towards, hit)
  drain(document, struck, now[struck], hit)
  show_damage(document, struck, hit)
end

function battle_motion.fall(document, now, who, at)
  local side = now[who]
  local id = who .. "-active"
  local away = who == "you" and -1 or 1
  effects.cover(document, id, "shadow", at, { { 0.3, FallenShade } }, true)
  pose.walk(document, who .. "-life", { at = at, keep = true }, { { seconds = 0.25, opacity = 0 } })
  pose.walk(document, id, {
    at = at,
    blocks = true,
    done = function()
      hide(document, id, true)
      hide(document, who .. "-life", true)
    end,
  }, {
    { seconds = 0.34, ease = ease.both, y = 14, angle = 5 * away, scale = 0.97 },
    { seconds = 0.12 },
  })
  timeline.add({
    key = who .. "#fall",
    at = at,
    seconds = 0.46,
    blocks = true,
    step = function() end,
    done = function()
      battle_motion.carry_off(document, side, who, away)
    end,
  })
end

-- The fallen creature and the forms under it go to the discard, the creature last so it stays on
-- top of them.
function battle_motion.carry_off(document, side, who, away)
  local spot = places.of(who, "field")
  local cards = {}
  for place = math.min(2, side.below_count) - 1, 0, -1 do
    hide(document, who .. "-below-" .. place, true)
    cards[#cards + 1] = {
      face = side.below[place],
      from = { x = spot.x, y = spot.y + 4, width = spot.width, angle = 0 },
    }
  end
  cards[#cards + 1] = {
    face = side.active,
    from = { x = spot.x, y = spot.y + 14, width = spot.width * 0.97, angle = 5 * away },
    shade = FallenShade,
  }
  travel.throw(document, who, side, cards, 0, true)
end

function battle_motion.rise(document, now, who)
  local spot, id = places.of(who, "field"), who .. "-active"
  local start = places.pose(places.top(who, "discard", now[who].discard), spot)
  document:get(who .. "-fighter"):set_class("flying", true)
  pose.walk(document, id, {
    from = start,
    blocks = true,
    done = function()
      document:get(who .. "-fighter"):set_class("flying", false)
    end,
  }, {
    { seconds = 0.56, ease = ease.glide, arc = 30, x = 0, y = -10, scale = 1.05 },
    { seconds = 0.2, ease = ease.both, y = 0, scale = 1 },
  })
  effects.cover(document, id, "light", 0.3, { { 0.2, 0.7 }, { 0.4, 0 } })
  effects.play(document, "light", 0.3, spot.x, spot.y, {
    seconds = 0.9,
    rise = 0.4,
    small = 0.6,
    large = 1.7,
    spin = 20,
  })
  effects.count(document, id .. "-hp", 0.5, 0.4, 0, now[who].hp)
end

function battle_motion.fizzle(document, who, at)
  local id = who .. "-played"
  effects.cover(document, id, "shadow", at + 0.1, { { 0.3, 0.65 } }, true)
  pose.walk(document, id, { at = at, blocks = true }, {
    { seconds = 0.08, ease = ease.sway, x = -5 },
    { seconds = 0.1, ease = ease.sway, x = 5 },
    { seconds = 0.1, ease = ease.sway, x = -3 },
    { seconds = 0.12, ease = ease.sway, x = 0 },
  })
end
