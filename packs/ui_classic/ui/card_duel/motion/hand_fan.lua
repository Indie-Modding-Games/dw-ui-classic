-- The player's hand and the backs of the rival's: a fan of the cards there are, so it closes when
-- one leaves; the card under the cursor comes up and stands straight.

hand_fan = {}

local Slots = 4
local Card = { width = 137.3, height = 186.7 }
local Fan = {
  middle = 640,
  top = 643.2,
  step = 128.2,
  straight_step = 118.67,
  -- On a touch screen no card covers the name of the next one.
  touch_step = 143,
  drop = 4.35,
  angle = 4.2,
  chosen = 598,
  pointed = 14,
}
-- The backs of the rival's hand spread over `span`, so a few of them still show round the portrait.
local Rival = {
  size = 4,
  left = 597.3,
  span = 184,
  step = 96,
  top = -74.7,
  rise = -6,
  turn = 180,
  fan = -6,
  width = 85.3,
  shape = 1.36,
}
local pointed = -1
local flying = {}
local shown = { hand = {}, cursor = -1 }

local function apart(one, other)
  return math.abs(one.x - other.x) + math.abs(one.y - other.y) > 0.1
end

local function rank(hand, slot)
  local before, all = 0, 0
  for other = 0, Slots - 1 do
    if hand[other] then
      all = all + 1
      before = before + (other < slot and 1 or 0)
    end
  end
  return before - (all - 1) / 2
end

-- The pose of a slot's card: its own corner is the table's, so the pose is its whole place.
local function spot(hand, slot, cursor)
  local from_middle = rank(hand, slot)
  local chosen = slot == cursor
  local step = chosen and Fan.straight_step or Fan.step
  if touch_input.active() then
    step = Fan.touch_step
  end
  local top = chosen and Fan.chosen or Fan.top + Fan.drop * from_middle ^ 2
  if slot == pointed and not chosen then
    top = top - Fan.pointed
  end
  return {
    x = Fan.middle + from_middle * step - Card.width / 2,
    y = top,
    angle = chosen and 0 or Fan.angle * from_middle,
  }
end

-- Where a card of the hand is drawn now, as a place of the table.
function hand_fan.place(slot)
  local at = pose.now("hand-" .. slot)
  return {
    x = at.x + Card.width / 2,
    y = at.y + Card.height / 2,
    width = Card.width * at.scale,
    angle = at.angle,
  }
end

-- The pose that draws a slot's card over a place of the table.
function hand_fan.over(place)
  return places.pose(place, { x = Card.width / 2, y = Card.height / 2, width = Card.width })
end

function hand_fan.spot(slot)
  return spot(shown.hand, slot, shown.cursor)
end

-- A card that flies to the hand is not the fan's until it lands.
function hand_fan.fly(slot, on)
  flying[slot] = on or nil
end

function hand_fan.fly_only(slots)
  flying = {}
  for _, slot in ipairs(slots) do
    flying[slot] = true
  end
end

local function settle(document, still)
  for slot = 0, Slots - 1 do
    local id = "hand-" .. slot
    if shown.hand[slot] and not flying[slot] then
      local goal = hand_fan.spot(slot)
      if still then
        timeline.stop(id)
        pose.put(document, id, goal)
      elseif apart(goal, pose.now(id)) then
        goal.seconds = slot == shown.cursor and 0.16 or 0.24
        goal.ease = ease.out
        pose.walk(document, id, { keep = true }, { goal })
      end
    end
  end
end

-- Each card goes to its place in the fan from wherever it is; `still` puts it there.
function hand_fan.draw(document, hand, cursor, still)
  shown = { hand = hand, cursor = cursor }
  settle(document, still)
end

-- The card under the mouse looks out a little; -1 for none.
function hand_fan.point(document, slot)
  pointed = slot
  settle(document, timeline.off())
end

function hand_fan.rival_place(place, count)
  local step = math.min(Rival.step, Rival.span / math.max(1, count - 1))
  local from_middle = place - (count == 1 and 1 or (count - 1) / 2)
  return {
    x = Rival.left + from_middle * step + Rival.width / 2,
    y = Rival.top + math.abs(from_middle) * Rival.rise + Rival.width * Rival.shape / 2,
    width = Rival.width,
    angle = Rival.turn + from_middle * Rival.fan,
  }
end

function hand_fan.rival_over(place)
  local home = { x = Rival.width / 2, y = Rival.width * Rival.shape / 2, width = Rival.width }
  return places.pose(place, home)
end

function hand_fan.draw_rival(document, count, back, still)
  for place = 0, Rival.size - 1 do
    local id = "rival-back-" .. place
    local element = document:get(id)
    element:set_class("hidden", place >= count)
    card_face.set_back(element, back)
    if place < count then
      local goal = hand_fan.rival_over(hand_fan.rival_place(place, count))
      if still or pose.now(id).y == 0 then
        pose.put(document, id, goal)
      elseif apart(goal, pose.now(id)) then
        goal.seconds = 0.24
        goal.ease = ease.out
        pose.walk(document, id, { keep = true }, { goal })
      end
    end
  end
end
