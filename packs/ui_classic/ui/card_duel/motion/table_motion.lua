-- The card duel's movements: the table is drawn as it is now, and what changed since the last
-- time is then shown moving there. `begin` lands what was still moving before the table is drawn
-- again, `play` starts the new movements after it.

table_motion = {}

local number = card_face.number
local Sides = { "you", "rival" }
local PointsShown = 3
local DeckSize = 30
local PageOut = 0.14
local Curtain = { stays = 0.15, opens = 0.35 }
local before, now = nil, nil
local changed, opening = false, false

local function empty_side(side)
  return {
    back = side.back,
    below = {},
    below_count = 0,
    charged = {},
    charged_count = 0,
    points = 0,
    deck = DeckSize,
    discard = 0,
    cards = 0,
    hp = 0,
    hp_full = 0,
    hp_lost = 0,
    wins = side.wins,
  }
end

-- A new duel: the hands are dealt from two whole decks.
function table_motion.open()
  now = nil
  opening = true
end

-- The table comes out of the dark. Returns when it is there.
local function open_curtain(document)
  local curtain = document:get("curtain")
  curtain:set_class("none", false)
  pose.walk(document, "curtain", {
    at = Curtain.stays,
    done = function()
      curtain:set_class("none", true)
    end,
  }, { { seconds = Curtain.opens, ease = ease.sway, opacity = 0 } })
  return Curtain.stays + Curtain.opens * 0.6
end

local function put_back(document)
  timeline.finish()
  loose.give_all_back(document)
  travel.reset()
  battle_motion.reset(document)
  for _, who in ipairs(Sides) do
    for _, part in ipairs({ "-damage", "-life", "-note", "-played" }) do
      pose.clear(document, who .. part)
    end
    -- A support without effect stays in the dark until it goes.
    if not now[who].support then
      effects.uncover(document, who .. "-played")
    end
  end
  pose.clear(document, "band")
end

function table_motion.begin(document)
  local read = board.read()
  changed = now == nil or not board.same(now, read)
  if not changed then
    return
  end
  before = now
    or { page = "", hand = {}, you = empty_side(read.you), rival = empty_side(read.rival) }
  now = read
  put_back(document)
end

-- The cards of the hand that went nowhere else on the table.
local function thrown_hand()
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

-- What a support adds to the attacks runs up once it is down.
local function count_attacks(document, who, at)
  local was, is = before[who].active, now[who].active
  if not was or not is or was.id ~= is.id or before.stage ~= "battle" then
    return
  end
  for slot = 0, 2 do
    local from, to = was.attacks[slot], is.attacks[slot]
    effects.count(document, who .. "-attack-" .. slot .. "-value", at, 0.4, from, to)
    effects.count(document, who .. "-active-value-" .. slot, at, 0.4, from, to)
  end
end

-- The backs the rival throws away for a new hand; only the last shows its face, on the pile.
local function thrown_rival_hand()
  local cards = {}
  if now.page ~= "rival_redrew" then
    return cards
  end
  for place = 0, before.rival.cards - 1 do
    cards[#cards + 1] = {
      face = now.rival.trash,
      from = hand_fan.rival_place(place, before.rival.cards),
      turn = 180,
      hidden = place < before.rival.cards - 1,
    }
  end
  return cards
end

local function thrown_by(who)
  local was, is = before[who], now[who]
  local cards = who == "you" and thrown_hand() or thrown_rival_hand()
  if was.support and not is.support then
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

local function play_creature(document, who, at)
  local was, is = before[who], now[who]
  if now.page == "revived" and now.page_side == who then
    battle_motion.rise(document, now, who)
  elseif is.active and not was.active then
    travel.place_creature(document, before, now, who, at)
  elseif is.active and (is.active.id ~= was.active.id or is.below_count ~= was.below_count) then
    battle_motion.evolve(document, before, now, who)
  end
end

local function play_side(document, who)
  local was, is = before[who], now[who]
  local cards = thrown_by(who)
  if #cards > 0 then
    table_view.show_discard(document, who, was.trash, was.discard)
  end
  local ends = travel.throw(document, who, is, cards, 0)
  local at = math.max(0, ends - 0.12)
  play_creature(document, who, at)
  if is.support and not was.support then
    travel.play_support(document, before, now, who, at)
  end
  if is.charged_count > was.charged_count then
    travel.charge(document, before, now, who, at)
  end
  effects.count(document, who .. "-points", at + 0.2, 0.4, was.points, is.points)
  effects.count(document, who .. "-points-count", at + 0.2, 0.4, was.points, is.points)
  for gem = was.wins, is.wins - 1 do
    pose.walk(document, who .. "-gem-" .. gem, { from = { scale = 0.3 } }, {
      { seconds = 0.3, ease = ease.out, scale = 1.7 },
      { seconds = 0.35, ease = ease.both, scale = 1 },
    })
  end
  return at
end

local function play_draws(document, at)
  local slots = {}
  for slot = 0, 3 do
    local was, is = before.hand[slot], now.hand[slot]
    if is and not (was and was.id == is.id) then
      slots[#slots + 1] = slot
    end
  end
  hand_fan.fly_only(slots)
  hand_fan.draw(document, now.hand, table_motion.cursor())
  travel.draw_hand(document, slots, now.you, at)
  local drawn = math.min(now.rival.cards, before.rival.deck - now.rival.deck)
  if drawn > 0 then
    travel.draw_rival(document, now.rival.cards - drawn, now.rival, at)
  end
end

-- The page opens `at` once the cards are down, so a stage's band never covers one that flies.
local function play_page(document, at)
  local page, side = now.page, now.page_side
  if page == "strike" then
    battle_motion.strike(document, now, side, at)
  elseif page == "knockout" then
    battle_motion.fall(document, now, side, at)
  elseif page == "support_failed" then
    battle_motion.fizzle(document, side, at)
  elseif page == "stage" or page == "rival_turn" then
    pose.enter(document, "band", 0.26, { x = -46, opacity = 0 }, at)
    pose.enter(document, "band-title", 0.34, { x = -40, opacity = 0 }, at + 0.05)
    pose.enter(document, "band-text", 0.34, { x = -40, opacity = 0 }, at + 0.12)
    pose.enter(document, "band-icon", 0.34, { scale = 0.6, opacity = 0 }, at + 0.02)
    return
  end
  if page ~= "" then
    pose.enter(document, side .. "-note", 0.2, nil, page == "strike" and at or 0)
  end
end

local function play_choices(document)
  if now.choosing == 1 and (before.choosing ~= 1 or before.step ~= now.step) then
    pose.enter(document, "hint", 0.2)
  end
  if now.stage == "battle" and before.stage ~= "battle" then
    for slot = 0, 2 do
      for _, who in ipairs(Sides) do
        local from = { x = who == "you" and 26 or -26, opacity = 0 }
        pose.enter(document, who .. "-attack-" .. slot, 0.24, from, slot * 0.05)
      end
    end
  end
end

function table_motion.cursor()
  return ui.setting("card_duel.spot") == "hand" and number("card_duel.spot.slot") or -1
end

function table_motion.play(document)
  local still = timeline.off()
  if not changed or still then
    hand_fan.draw(document, now.hand, table_motion.cursor(), still)
    hand_fan.draw_rival(document, now.rival.cards, now.rival.back, still)
    return
  end
  changed = false
  travel.remember()
  hand_fan.draw_rival(document, now.rival.cards, now.rival.back)
  local at, down = 0, 0
  if opening then
    at = open_curtain(document)
    down = at
  end
  opening = false
  for _, who in ipairs(Sides) do
    at = math.max(at, play_side(document, who))
  end
  down = math.max(down, timeline.ends())
  for _, who in ipairs(Sides) do
    count_attacks(document, who, down)
  end
  play_draws(document, at)
  play_page(document, down)
  play_choices(document)
end

-- The page's words, numbers and band go before the next page comes.
function table_motion.leave_page(document, done)
  if timeline.off() then
    done()
    return
  end
  for _, id in ipairs({ "you-note", "rival-note", "you-damage", "rival-damage" }) do
    pose.walk(
      document,
      id,
      { keep = true },
      { { seconds = PageOut, ease = ease.sway, opacity = 0 } }
    )
  end
  timeline.add({
    key = "#page",
    seconds = PageOut,
    blocks = true,
    step = function() end,
    done = done,
  })
  pose.walk(document, "band", { keep = true }, {
    { seconds = PageOut, ease = ease.into, x = 46, opacity = 0 },
  })
end
