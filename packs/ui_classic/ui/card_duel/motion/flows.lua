-- Which cards left their place between two boards and where they went: the discard or the deck. The
-- hand of the player and what lies on the table are known by card; the rest by the counts alone.

flows = {}

local PointsShown = 3

-- The cards of the hand that went nowhere else on the table.
local function left_hand(before, now)
  local taken = {}
  local function take(face, had)
    if face and not had then
      taken[face.id] = (taken[face.id] or 0) + 1
    end
  end
  take(now.you.support, before.you.support)
  if now.you.below_count > before.you.below_count or not before.you.active then
    take(now.you.active)
  end
  if now.you.charged_count > before.you.charged_count then
    take(now.you.charged[now.you.charged_count - 1])
  end
  local cards = {}
  for slot = 0, 3 do
    local was, is = before.hand[slot], now.hand[slot]
    if was and not (is and is.id == was.id) then
      if (taken[was.id] or 0) > 0 then
        taken[was.id] = taken[was.id] - 1
      else
        cards[#cards + 1] = { face = was, from = travel.left[slot] }
      end
    end
  end
  return cards
end

-- The rival's, as backs: the whole hand when it asks for a new one, else those it did not play.
local function left_rival_hand(before, now)
  local was, is = before.rival, now.rival
  local count = was.cards
  if now.page ~= "rival_redrew" then
    local played = is.charged_count > was.charged_count and 1 or 0
    played = played + (is.support and not was.support and 1 or 0)
    local arrived = is.below_count > was.below_count or is.active and not was.active
    count = was.cards - is.cards - played - (arrived and now.page ~= "revived" and 1 or 0)
  end
  local cards = {}
  for place = 0, count - 1 do
    cards[#cards + 1] = { from = hand_fan.rival_place(place, was.cards), turn = 180 }
  end
  return cards
end

-- The slot of the hand a card on the table was taken back to, and where it was.
function flows.taken_back(before, now)
  local support = before.you.support
  if not support or now.you.support or now.you.discard ~= before.you.discard then
    return nil
  end
  for slot = 0, 3 do
    local was, is = before.hand[slot], now.hand[slot]
    if is and is.id == support.id and not (was and was.id == is.id) then
      return { slot = slot, from = places.of("you", "support") }
    end
  end
end

-- Whether the support a side had is gone for good.
local function support_left(before, now, who)
  local gone = before[who].support and not now[who].support
  return gone and not (who == "you" and flows.taken_back(before, now))
end

local function left_table(before, now, who)
  local was, is = before[who], now[who]
  local cards = {}
  if support_left(before, now, who) then
    cards[#cards + 1] = { face = was.support, from = places.of(who, "support") }
  end
  if is.charged_count < was.charged_count then
    local first = math.max(0, was.charged_count - PointsShown)
    for place = 0, math.min(PointsShown, was.charged_count) - 1 do
      cards[#cards + 1] = { face = was.charged[first + place], from = places.points(who, place) }
    end
  end
  local fell = before.page == "knockout" and before.page_side == who
  if was.active and not is.active and not fell then
    cards[#cards + 1] = { face = was.active, from = places.of(who, "field") }
  end
  return cards
end

-- The cards the discard got between the boards, without the ones known to come from the table:
-- negative when it lost some.
local function discard_gain(before, now, who)
  local was, is = before[who], now[who]
  local known = math.max(0, was.charged_count - is.charged_count)
  if support_left(before, now, who) then
    known = known + 1
  end
  if was.active and not is.active then
    known = known + 1 + was.below_count
  end
  return is.discard - was.discard - known
end

local function append(list, cards)
  for _, card in ipairs(cards) do
    list[#list + 1] = card
  end
end

-- The cards of a side to throw to the discard and those that go back to the deck.
function flows.of(before, now, who)
  local was, is = before[who], now[who]
  local hand = who == "you" and left_hand(before, now) or left_rival_hand(before, now)
  local thrown, returned = {}, {}
  local gain = discard_gain(before, now, who)
  for order, card in ipairs(hand) do
    if order <= gain then
      card.hidden = card.turn and not (order == #hand and is.trash)
      card.face = card.face or not card.hidden and is.trash or nil
      thrown[#thrown + 1] = card
    else
      returned[#returned + 1] = card
    end
  end
  append(thrown, left_table(before, now, who))
  if was.deck > is.deck and gain > #hand then
    append(thrown, piles.milled(who, was, is, math.min(gain - #hand, was.deck - is.deck)))
  elseif gain < 0 then
    append(returned, piles.recovered(who, was, -gain))
  end
  return thrown, returned
end
