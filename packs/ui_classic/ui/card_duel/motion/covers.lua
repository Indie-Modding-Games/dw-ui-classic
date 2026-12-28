-- How what covers the table comes and goes: the closer look flies out of the card it shows and back
-- to it, the deck's cards are laid down and the windows rise. The document hides a cover once it
-- has left.

covers = { looked = nil }

local Closer = { x = 366.7, y = 352.4, width = 293.3 }
local Look = { opens = 0.34, closes = 0.26, arc = 16, panel = 0.22, turns = 0.18 }
local Window = { opens = 0.24, closes = 0.18 }
local Laid = { seconds = 0.26, apart = 0.014 }
local Words = { "info-panel", "info-hint" }
local shown = {}

-- A new show of the document: what is open then is there at once.
function covers.open()
  shown = {}
  covers.looked = nil
end

local function in_zone(now, who, zone, id)
  local side = now[who]
  local function is(face)
    return face ~= nil and face.id == id
  end
  if zone == "active" and is(side.active) then
    return places.of(who, "field")
  elseif zone == "played" and is(side.support) then
    return places.of(who, "support")
  elseif zone == "points" and is(side.charged[side.charged_count - 1]) then
    return places.points(who, math.min(3, side.charged_count) - 1)
  elseif zone == "discard" and is(side.trash) then
    return places.top(who, "discard", side.discard)
  elseif zone == "below" and is(side.below[0]) then
    return places.of(who, "field")
  end
end

-- Where the table shows a card: the one that was pressed, then the hand, then the rest.
function covers.on_table(now, id)
  local zone, side = (covers.looked or ""):match("^look:(%a+):(%d)$")
  local pressed = zone and in_zone(now, side == "0" and "you" or "rival", zone, id)
  if pressed then
    return pressed
  end
  for _, slot in ipairs({ table_motion.cursor(), 0, 1, 2, 3 }) do
    local card = now.hand[slot]
    if card and card.id == id then
      return hand_fan.place(slot)
    end
  end
  for _, name in ipairs({ "active", "played", "points", "below", "discard" }) do
    for _, who in ipairs({ "you", "rival" }) do
      local place = in_zone(now, who, name, id)
      if place then
        return place
      end
    end
  end
end

-- The pose of the closer look over a card's place; without one it comes from a little lower.
local function over(place)
  if place then
    return places.pose(place, Closer)
  end
  return { y = 30, scale = 0.9, opacity = 0 }
end

local function fly_out(document, place)
  local start = over(place)
  card_sounds.play("look_open")
  pose.walk(document, "info-card", { from = start }, {
    {
      seconds = Look.opens,
      ease = ease.glide,
      arc = Look.arc,
      x = 0,
      y = 0,
      angle = 0,
      scale = 1,
      opacity = 1,
    },
  })
  for _, id in ipairs(Words) do
    pose.enter(document, id, Look.panel, { x = 34, opacity = 0 }, Look.opens * 0.45)
  end
  document:get("info"):set_class("hidden", false)
end

-- The closer look is gone, or there at once.
local function settle(document, hidden)
  for _, id in ipairs(Words) do
    timeline.stop(id)
    pose.clear(document, id)
  end
  document:get("info"):set_class("hidden", hidden)
end

local function fly_back(document, place)
  local goal = over(place)
  card_sounds.play("look_close")
  goal.seconds = Look.closes
  goal.ease = ease.glide
  goal.arc = Look.arc
  for _, id in ipairs(Words) do
    pose.walk(
      document,
      id,
      { keep = true },
      { { seconds = Look.closes * 0.6, ease = ease.out, opacity = 0 } }
    )
  end
  pose.walk(document, "info-card", {
    done = function()
      settle(document, true)
    end,
  }, { goal })
end

-- The closer look at card `id`, nil when it is closed: `place` finds where a card is, and `step` is
-- the way the cards were turned.
function covers.look(document, id, step, place)
  local was = shown.info
  shown.info = id or false
  if was == nil or timeline.off() then
    timeline.stop("info-card")
    pose.clear(document, "info-card")
    settle(document, id == nil)
  elseif id and not was then
    fly_out(document, place(id))
  elseif was and not id then
    fly_back(document, place(was))
    covers.looked = nil
  elseif id and was ~= id then
    covers.looked = nil
    card_sounds.play("turn")
    pose.walk(document, "info-card", { from = { x = 26 * step, opacity = 0.2 } }, {
      { seconds = Look.turns, ease = ease.out, x = 0, opacity = 1 },
    })
  end
end

-- A window, or the shade behind it, that is to be `on`.
function covers.set(document, id, on)
  local was = shown[id]
  shown[id] = on
  local element = document:get(id)
  if was == nil or timeline.off() then
    timeline.stop(id)
    pose.clear(document, id)
    element:set_class("hidden", not on)
  elseif on and not was then
    local from = id == "shade" and { opacity = 0 } or { y = 18, scale = 0.95, opacity = 0 }
    pose.enter(document, id, Window.opens, from)
    element:set_class("hidden", false)
    if id ~= "shade" then
      card_sounds.play("look_open")
    end
  elseif was and not on then
    if id ~= "shade" then
      card_sounds.play("look_close")
    end
    pose.walk(document, id, {
      done = function()
        element:set_class("hidden", true)
      end,
    }, { { seconds = Window.closes, ease = ease.both, opacity = 0 } })
  end
  -- What fades away takes no more presses.
  element:set_class("leaving", not on)
end

-- The deck's cards, laid down one after another the first time they show.
function covers.lay(document, count)
  if shown.deck or timeline.off() then
    return
  end
  shown.deck = true
  card_sounds.play("shuffle")
  for index = 0, count - 1 do
    pose.enter(
      document,
      "deck-" .. index,
      Laid.seconds,
      { y = 34, scale = 0.92, opacity = 0 },
      index * Laid.apart
    )
  end
end
