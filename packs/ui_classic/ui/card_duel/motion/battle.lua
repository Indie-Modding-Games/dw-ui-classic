-- The movements of the creatures on the field: turning into another, striking, falling and getting
-- up again. A knocked out card stays on the discard as a copy until the next board shows it there.

battle_motion = {}

local Contact = { x = 640, y = 330 }
local Clash = { back = 0.16, lunge = 0.15, home = 0.42, reach = 96 }
local LifeWidth = 158.7
local Mend = 0.45
local Evolve = { gathers = 0.34, turns = 0.2, opens = 0.24, lands = 0.2 }
local Joins = { seconds = 0.46, melts = 0.2, arc = 26, meets = 0.36 }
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

-- The card it turns into flies onto the creature and melts in its light. Returns when the light
-- starts: at once for a change that no card brings.
local function join(document, before, now, who, spot)
  if now[who].below_count <= before[who].below_count then
    return 0
  end
  local from, hidden = travel.origin(before, now, who, now[who].active.id)
  local card = loose.take(document, now[who].active, now[who].back, spot)
  if not card then
    return 0
  end
  local start, over = loose.over(card, from), loose.over(card, spot)
  start.turn = hidden and 180 or 0
  start.angle = hidden and 0 or start.angle
  pose.walk(document, card, {
    from = start,
    blocks = true,
    done = function()
      loose.give_back(document, card)
    end,
  }, {
    {
      seconds = Joins.seconds,
      ease = ease.glide,
      arc = Joins.arc,
      x = over.x,
      y = over.y - 6,
      angle = 0,
      turn = 0,
      scale = 1.02,
    },
    { seconds = Joins.melts, ease = ease.both, y = over.y, scale = 0.86, opacity = 0 },
  })
  card_sounds.play("slide")
  effects.cover(
    document,
    card,
    "light",
    Joins.meets,
    { { Joins.seconds - Joins.meets, 0.8 } },
    true
  )
  return Joins.meets
end

function battle_motion.evolve(document, before, now, who)
  local spot = places.of(who, "field")
  local id = who .. "-active"
  local old = before[who].active and loose.take(document, before[who].active, now[who].back, spot)
  local starts = join(document, before, now, who, spot)
  local turned = starts + Evolve.gathers + Evolve.turns
  card_sounds.play("evolve", starts + Evolve.gathers * 0.5)
  living_table.answer("evolve", who, starts + Evolve.gathers * 0.5)
  effects.play(document, "light", starts, spot.x, spot.y, {
    seconds = turned - starts + Evolve.opens + 0.5,
    rise = 0.45,
    small = 0.5,
    large = 1.9,
    spin = 24,
  })
  if old then
    local over = loose.over(old, spot)
    effects.cover(document, old, "light", starts + 0.06, { { turned - starts - 0.06, 0.95 } })
    pose.walk(document, old, {
      from = over,
      at = starts,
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

-- The life runs from one value to another; the light part shows a moment longer what was lost.
local function run_life(document, who, side, from, to, at)
  local full = math.max(1, side.hp_full)
  local left, before = math.min(1, to / full), math.min(1, from / full)
  local bar, lost = document:get(who .. "-life-left"), document:get(who .. "-life-lost")
  local function slide(element, name, seconds, wait)
    timeline.add({
      key = who .. name,
      at = at + wait,
      seconds = seconds,
      step = function(time)
        local share = before + (left - before) * ease.both(time / seconds)
        element:set_property("width", string.format("%.1fdp", LifeWidth * share))
      end,
    })
  end
  slide(bar, "#life", Mend, 0)
  local struck = side.hp_lost > 0 and to < from
  slide(lost, "#lost", struck and 0.5 or Mend, struck and 0.35 or 0)
  effects.count(document, who .. "-active-hp", at, Mend, from, to)
end

-- What changes on a creature that stays, other than by a strike on it: its life and its attacks run
-- to their new values and the card shines. One that is `struck` has its life told by the strike.
function battle_motion.change(document, was, is, who, at, struck)
  local changed = not struck and was.active.hp ~= is.active.hp
  if changed then
    run_life(document, who, is, was.hp, is.hp, at)
  end
  for slot = 0, 2 do
    local from, to = was.active.attacks[slot], is.active.attacks[slot]
    changed = changed or from ~= to
    effects.count(document, who .. "-attack-" .. slot .. "-value", at, 0.4, from, to)
    effects.count(document, who .. "-active-value-" .. slot, at, 0.4, from, to)
  end
  if changed and not struck then
    effects.cover(document, who .. "-active", "light", at, { { 0.12, 0.32 }, { 0.36, 0 } })
  end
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

-- The forms under a creature go with it.
local function with_forms(document, who, side, how, steps)
  for place = 0, math.min(2, side.below_count) - 1 do
    pose.walk(document, who .. "-below-" .. place, { at = how.at }, steps)
  end
  pose.walk(document, who .. "-active", how, steps)
end

local function shake(document, who, side, away, at)
  local id = who .. "-active"
  with_forms(document, who, side, { at = at, blocks = true }, {
    { seconds = 0.07, ease = ease.out, x = 24 * away, angle = 4 * away },
    { seconds = 0.11, ease = ease.sway, x = -9 * away, angle = -2 * away },
    { seconds = 0.11, ease = ease.sway, x = 5 * away, angle = 1 * away },
    { seconds = 0.14, ease = ease.sway, x = 0, angle = 0 },
  })
  effects.cover(document, id, "light", at, { { 0.04, 0.6 }, { 0.22, 0 } })
end

-- What a support gave the struck creature before the strike shows first. Returns when it is there.
local function mend(document, was, is, who, at)
  local whole = is.hp + is.hp_lost
  local stays = was.active and is.active and was.active.id == is.active.id
  if is.hp_lost <= 0 or not stays or was.hp == whole then
    return at
  end
  run_life(document, who, is, was.hp, whole, at)
  local spot = places.of(who, "field")
  effects.play(document, "light", at, spot.x, spot.y, {
    seconds = 0.6,
    rise = 0.4,
    small = 0.6,
    large = 1.4,
    strength = 0.5,
    spin = 12,
  })
  return at + Mend
end

function battle_motion.strike(document, before, now, who, at)
  local struck = who == "you" and "rival" or "you"
  local mended = mend(document, before[struck], now[struck], struck, at)
  local waits = mended > at
  at = mended + (now[struck].hp_lost > 0 and living_figures.windup() or 0)
  local towards = who == "you" and 1 or -1
  local hit = at + Clash.back + Clash.lunge
  local fighter = document:get(who .. "-fighter")
  fighter:set_class("flying", true)
  with_forms(document, who, now[who], {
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
  card_sounds.play("step", at + Clash.back)
  if now[struck].hp_lost <= 0 then
    return
  end
  card_sounds.play("hit", hit)
  living_table.answer("hit", struck, hit)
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
  shake(document, struck, now[struck], towards, hit)
  local side = now[struck]
  local function lose(from)
    run_life(document, struck, side, side.hp + side.hp_lost, side.hp, from)
  end
  if waits then
    timeline.add({
      key = struck .. "#loses",
      at = hit,
      seconds = 0,
      step = function() end,
      done = function()
        lose(0)
      end,
    })
  else
    lose(hit)
  end
  show_damage(document, struck, hit)
end

function battle_motion.fall(document, now, who, at)
  local side = now[who]
  local id = who .. "-active"
  local away = who == "you" and -1 or 1
  card_sounds.play("knockout", at)
  living_table.answer("knockout", who, at)
  effects.cover(document, id, "shadow", at, { { 0.3, FallenShade } }, true)
  pose.walk(document, who .. "-life", { at = at, keep = true }, { { seconds = 0.25, opacity = 0 } })
  with_forms(document, who, side, {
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
      from = { x = spot.x, y = spot.y + 18, width = spot.width * 0.97, angle = 5 * away },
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
  card_sounds.play("evolve", 0.24)
  living_table.answer("evolve", who, 0.24)
  card_sounds.play("place", 0.68)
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
  card_sounds.play("slide", at)
  effects.cover(document, id, "shadow", at + 0.1, { { 0.3, 0.65 } }, true)
  pose.walk(document, id, { at = at, blocks = true }, {
    { seconds = 0.08, ease = ease.sway, x = -5 },
    { seconds = 0.1, ease = ease.sway, x = 5 },
    { seconds = 0.1, ease = ease.sway, x = -3 },
    { seconds = 0.12, ease = ease.sway, x = 0 },
  })
end
