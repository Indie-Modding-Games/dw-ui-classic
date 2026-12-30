-- What goes between the piles and the hands besides the draw: the shuffle, cards from the deck
-- straight to the discard, back from the discard, and from a hand to the deck. They are copies that
-- show their back wherever nobody has seen the card.

piles = {}

local Shuffle = { packets = 3, seconds = 0.26, apart = 0.13, rise = 62, tilt = 7 }
local Return = { seconds = 0.5, apart = 0.07, arc = 22 }
local MostCopies = 4
local Appear = 0.01

-- Packets of the deck come out of it and fall back on top. Returns when the last is down.
function piles.shuffle(document, who, side, at)
  local top = places.top(who, "deck", side.deck)
  local away = who == "you" and -1 or 1
  local ends = at
  if side.deck > 1 then
    card_sounds.play("shuffle", at)
    living_table.answer("shuffle", who, at)
  end
  for packet = 0, Shuffle.packets - 1 do
    local id = side.deck > 1 and loose.take(document, nil, side.back, top)
    if id then
      local rest = loose.over(id, top)
      rest.turn = 180
      local tilt = Shuffle.tilt * (packet % 2 == 0 and 1 or -1)
      pose.walk(document, id, {
        from = rest,
        at = at + packet * Shuffle.apart,
        blocks = true,
        done = function()
          loose.give_back(document, id)
        end,
      }, {
        {
          seconds = Shuffle.seconds,
          ease = ease.sway,
          y = rest.y + Shuffle.rise * away,
          angle = tilt,
        },
        { seconds = Shuffle.seconds, ease = ease.sway, y = rest.y, angle = 0 },
      })
      ends = at + packet * Shuffle.apart + Shuffle.seconds * 2
    end
  end
  return ends
end

-- Cards go to the top of a side's deck, each with its `face` (none for one nobody saw) and where it
-- leaves `from`, and turn over on their way. One that `waits` is not seen until it leaves. Returns
-- when the last is there.
function piles.to_deck(document, who, side, cards, at)
  local top = places.top(who, "deck", side.deck)
  local ends = at
  for order = 1, math.min(MostCopies, #cards) do
    local card = cards[order]
    local id = loose.take(document, card.face, side.back, card.from)
    if id then
      local start, goal = loose.over(id, card.from), loose.over(id, top)
      start.turn = card.face and 0 or 180
      start.opacity = card.waits and 0 or 1
      goal.seconds = Return.seconds
      goal.ease = ease.glide
      goal.arc = Return.arc
      goal.angle = 0
      goal.turn = 180
      ends = at + (order - 1) * Return.apart
      pose.walk(document, id, {
        from = start,
        at = ends,
        blocks = true,
        done = function()
          loose.give_back(document, id)
        end,
      }, { { seconds = Appear, opacity = 1 }, goal })
      ends = ends + Return.seconds
    end
  end
  card_sounds.play("slide", at)
  card_sounds.play("place", ends - 0.06)
  return ends
end

-- `count` cards that leave the top of the deck for the discard, for travel.throw: only the last
-- shows its face, the one the discard now has on top.
function piles.milled(who, was, is, count)
  local cards = {}
  for order = 1, math.min(MostCopies, count) do
    local last = order == math.min(MostCopies, count)
    cards[order] = {
      face = last and is.trash or nil,
      from = places.top(who, "deck", was.deck),
      turn = 180,
      hidden = not last,
    }
  end
  return cards
end

-- `count` cards that go from the discard back to the deck.
function piles.recovered(who, was, count)
  local cards = {}
  for order = 1, math.min(MostCopies, count) do
    cards[order] = {
      face = order == 1 and was.trash or nil,
      from = places.top(who, "discard", was.discard),
      waits = true,
    }
  end
  return cards
end
