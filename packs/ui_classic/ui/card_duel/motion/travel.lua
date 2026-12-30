-- The cards' journeys between two boards: drawn from the deck, played, charged as points, thrown
-- away. Cards that stay on the table fly themselves from where they were; the ones that go to the
-- discard fly as copies, and the pile keeps its old top until they land.

travel = { left = {} }

local Draw = { seconds = 0.68, apart = 0.14, arc = 34 }
local Play = { seconds = 0.56, lands = 0.18, arc = 30, lift = 1.05 }
local Charge = { seconds = 0.48, arc = 22 }
local Support = { seconds = 0.5, waits = 0.08, turns = 0.45, arc = 20 }
local Leave = { seconds = 0.5, apart = 0.07, arc = 18 }
local PointsShown = 3
local kept = {}

-- The discard keeps what it showed before while something flies to it.
function travel.keeps(name)
  return kept[name] == true
end

local function raise(document, id, on)
  document:get(id):set_class("flying", on)
end

-- The slot of the player's hand a card left from.
local function slot_left(before, now, id)
  for slot = 0, 3 do
    local was, is = before.hand[slot], now.hand[slot]
    if was and was.id == id and not (is and is.id == id) then
      return slot
    end
  end
end

-- Where a card that has just been played or charged comes from: the hand, or the deck's top.
function travel.origin(before, now, who, id)
  if who == "you" then
    local slot = slot_left(before, now, id)
    return slot and travel.left[slot] or places.top(who, "deck", now.you.deck), slot == nil
  end
  if before.rival.cards > 0 and now.rival.deck == before.rival.deck then
    return hand_fan.rival_place((before.rival.cards - 1) // 2, before.rival.cards), true
  end
  return places.top(who, "deck", now[who].deck), true
end

-- Where the hand's cards were drawn before this change.
function travel.remember()
  travel.left = {}
  for slot = 0, 3 do
    travel.left[slot] = hand_fan.place(slot)
  end
end

function travel.place_creature(document, before, now, who, at)
  local id = who .. "-active"
  local from, hidden = travel.origin(before, now, who, now[who].active.id)
  local start = places.pose(from, places.of(who, "field"))
  start.turn = hidden and 180 or 0
  start.angle = hidden and 0 or start.angle
  card_face.set_back(document:get(id), now[who].back)
  raise(document, who .. "-fighter", true)
  for _, part in ipairs({ "-life", "-first" }) do
    pose.enter(document, who .. part, 0.2, nil, at + Play.seconds + Play.lands)
  end
  pose.walk(document, id, {
    from = start,
    at = at,
    blocks = true,
    done = function()
      raise(document, who .. "-fighter", false)
    end,
  }, {
    {
      seconds = Play.seconds,
      ease = ease.glide,
      arc = Play.arc,
      x = 0,
      y = -10,
      angle = 0,
      turn = 0,
      scale = Play.lift,
    },
    { seconds = Play.lands, ease = ease.glide, y = 0, scale = 1 },
  })
  card_sounds.play("slide", at)
  card_sounds.play("place", at + Play.seconds + Play.lands * 0.5)
  living_table.answer("place", who, at + Play.seconds + Play.lands * 0.5)
  local spot = places.of(who, "field")
  effects.play(document, "dust", at + Play.seconds + Play.lands * 0.6, spot.x, spot.y + 100, {
    seconds = 0.5,
    small = 0.7,
    large = 1.15,
    strength = 0.8,
  })
end

-- Returns when it lies there, face up.
function travel.play_support(document, before, now, who, at)
  local id = who .. "-played"
  local from, hidden = travel.origin(before, now, who, now[who].support.id)
  local start = places.pose(from, places.of(who, "support"))
  start.turn = hidden and 180 or 0
  start.angle = hidden and 0 or start.angle
  card_face.set_back(document:get(id), now[who].back)
  raise(document, who .. "-support", true)
  pose.enter(document, who .. "-support-tag", 0.2, { opacity = 0 }, at + Support.seconds)
  local steps = {
    {
      seconds = Support.seconds,
      ease = ease.glide,
      arc = Support.arc,
      x = 0,
      y = 0,
      angle = 0,
      scale = 1,
    },
  }
  card_sounds.play("slide", at)
  card_sounds.play("place", at + Support.seconds - 0.06)
  if hidden then
    card_sounds.play("turn", at + Support.seconds + Support.waits)
    steps[2] = { seconds = Support.waits }
    steps[3] = { seconds = Support.turns, ease = ease.glide, arc = 8, turn = 0 }
  end
  local ends = at
  for _, step in ipairs(steps) do
    ends = ends + step.seconds
  end
  pose.walk(document, id, {
    from = start,
    at = at,
    blocks = true,
    done = function()
      raise(document, who .. "-support", false)
    end,
  }, steps)
  return ends
end

function travel.charge(document, before, now, who, at)
  local count = math.min(PointsShown, now[who].charged_count)
  local place = count - 1
  local home = places.points(who, place)
  local newest = now[who].charged[now[who].charged_count - 1]
  local from, hidden = travel.origin(before, now, who, newest.id)
  local id = who .. "-points-" .. place
  local start = places.pose(from, home)
  start.turn = hidden and 180 or 0
  card_face.set_back(document:get(id), now[who].back)
  if before[who].charged_count >= PointsShown then
    for moved = 0, PointsShown - 2 do
      local target = places.points(who, moved)
      local old = places.pose(places.points(who, moved + 1), target)
      local goal = { x = 0, y = 0, angle = target.angle, seconds = 0.3, ease = ease.glide }
      pose.walk(document, who .. "-points-" .. moved, { from = old, at = at }, { goal })
    end
  end
  card_sounds.play("slide", at)
  card_sounds.play("points", at + Charge.seconds - 0.05)
  raise(document, who .. "-points-pile", true)
  pose.walk(document, id, {
    from = start,
    at = at,
    blocks = true,
    done = function()
      raise(document, who .. "-points-pile", false)
    end,
  }, {
    {
      seconds = Charge.seconds,
      ease = ease.glide,
      arc = Charge.arc,
      x = 0,
      y = 0,
      angle = home.angle,
      turn = 0,
      scale = 1,
    },
  })
end

-- The hand's new cards come from the deck; the one of the slot `back`, if any, from the place it
-- was taken back from.
function travel.draw_hand(document, slots, side, at, back)
  if #slots > 0 then
    living_table.answer("draw", "you", at)
  end
  for order, slot in ipairs(slots) do
    local id = "hand-" .. slot
    local start = hand_fan.over(places.top("you", "deck", side.deck))
    start.turn = 180
    if back and back.slot == slot then
      start = hand_fan.over(back.from)
    end
    card_face.set_back(document:get(id), side.back)
    card_sounds.play("draw", at + (order - 1) * Draw.apart)
    local goal = hand_fan.spot(slot)
    goal.seconds = Draw.seconds
    goal.ease = ease.glide
    goal.arc = Draw.arc
    goal.turn = 0
    goal.scale = 1
    pose.walk(document, id, {
      from = start,
      at = at + (order - 1) * Draw.apart,
      blocks = true,
      keep = true,
      done = function()
        hand_fan.fly(slot, false)
      end,
    }, { goal })
  end
end

function travel.draw_rival(document, first, side, at)
  living_table.answer("draw", "rival", at)
  local count = side.cards
  for place = first, count - 1 do
    local goal = hand_fan.rival_over(hand_fan.rival_place(place, count))
    local start = hand_fan.rival_over(places.top("rival", "deck", side.deck))
    start.angle = 90
    goal.seconds = Draw.seconds
    goal.ease = ease.glide
    card_sounds.play("draw", at + (place - first) * Draw.apart)
    pose.walk(document, "rival-back-" .. place, {
      from = start,
      at = at + (place - first) * Draw.apart,
      keep = true,
    }, { goal })
  end
end

-- Sends copies of `cards` to a side's discard, one after another: each with its `face`, where it
-- leaves `from`, its `turn`, `hidden` for its back all the way and the `shade` it leaves with.
-- They stay on the pile until the last lands, or, with `stay`, until the next board. Returns when
-- it ends.
function travel.throw(document, who, side, cards, at, stay)
  local name = who .. "-discard"
  local flown = {}
  for _, card in ipairs(cards) do
    local id = loose.take(document, card.face, side.back, card.from)
    if id then
      flown[#flown + 1] =
        { id = id, from = card.from, turn = card.turn, hidden = card.hidden, shade = card.shade }
    end
  end
  if #flown == 0 then
    return at
  end
  kept[name] = true
  local top = places.top(who, "discard", side.discard + (stay and #flown or 0))
  for order, card in ipairs(flown) do
    local start, pile = loose.over(card.id, card.from), loose.over(card.id, top)
    start.turn = card.turn or 0
    if card.shade then
      effects.cover(document, card.id, "shadow", at, { { Leave.seconds, 0 } }, false, card.shade)
    end
    pose.walk(document, card.id, {
      from = start,
      at = at + (order - 1) * Leave.apart,
      blocks = true,
      keep = true,
      done = order == #flown and not stay and function()
        travel.landed(document, who)
        for _, one in ipairs(flown) do
          loose.give_back(document, one.id)
        end
      end or nil,
    }, {
      {
        seconds = Leave.seconds,
        ease = ease.glide,
        arc = Leave.arc,
        x = pile.x,
        y = pile.y,
        scale = pile.scale,
        angle = 0,
        turn = card.hidden and 180 or 0,
      },
    })
  end
  local ends = at + Leave.seconds + (#flown - 1) * Leave.apart
  card_sounds.play("slide", at)
  card_sounds.play("place", ends - 0.06)
  return ends
end

function travel.landed(document, who)
  kept[who .. "-discard"] = nil
  table_view.draw_discard(document, who)
end

-- The discard shows what is left in it when its cards leave for the deck, `at`.
function travel.uncover_discard(document, who, at)
  timeline.add({
    key = "#discard-" .. who,
    seconds = at,
    blocks = true,
    step = function() end,
    done = function()
      travel.landed(document, who)
    end,
  })
end

function travel.reset()
  kept = {}
end
