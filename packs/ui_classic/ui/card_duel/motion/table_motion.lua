-- The card duel's movements: the table is drawn as it is now, and what changed since the last
-- time is then shown moving there. `begin` lands what was still moving before the table is drawn
-- again, `play` starts the new movements after it.

table_motion = {}

local number = card_face.number
local Sides = { "you", "rival" }
local DeckSize = 30
local PageOut = 0.14
local ChosenStep = 9
local AttacksStep = 14
-- How much is seen of an attack that was not chosen (structure.rcss).
local PassedOpacity = 0.45
local Curtain = { stays = 0.15, opens = 0.35 }
local before, now = nil, nil
local changed, opening = false, false
local spot = ""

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

-- What a support or an effect changes on a creature runs once the cards are down.
local function change_creature(document, who, at)
  local was, is = before[who], now[who]
  local stays = was.active and is.active and was.active.id == is.active.id
  if stays and was.below_count == is.below_count and now.page ~= "revived" then
    battle_motion.change(document, was, is, who, at, now.page == "strike" and is.hp_lost > 0)
  end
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

-- A support does its work once it lies there: what it moves between the piles waits. Returns when.
local function lay_supports(document)
  local ends = 0
  for _, who in ipairs(Sides) do
    if now[who].support and not before[who].support then
      ends = math.max(ends, travel.play_support(document, before, now, who, 0))
    end
  end
  return ends
end

local function play_side(document, who, starts, laid)
  local was, is = before[who], now[who]
  local cards, returned = flows.of(before, now, who)
  if #cards + #returned > 0 then
    table_view.show_discard(document, who, was.trash, was.discard)
  end
  local ends = travel.throw(document, who, is, cards, laid)
  effects.count(document, who .. "-deck-count", laid, 0.5, was.deck, is.deck)
  if #returned > 0 then
    if #cards == 0 then
      travel.uncover_discard(document, who, laid)
    end
    ends = math.max(ends, piles.to_deck(document, who, is, returned, laid))
    ends = piles.shuffle(document, who, is, ends)
  elseif starts then
    ends = piles.shuffle(document, who, is, starts)
  end
  local at = math.max(0, ends - 0.12)
  play_creature(document, who, at)
  if is.charged_count > was.charged_count then
    travel.charge(document, before, now, who, at)
  end
  effects.count(document, who .. "-points", at + 0.2, 0.4, was.points, is.points)
  effects.count(document, who .. "-points-count", at + 0.2, 0.4, was.points, is.points)
  if is.wins > was.wins then
    card_sounds.play("win")
    living_table.answer("win", who)
  end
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
  travel.draw_hand(document, slots, now.you, at, flows.taken_back(before, now))
  local drawn = math.min(now.rival.cards, before.rival.deck - now.rival.deck)
  if drawn > 0 then
    travel.draw_rival(document, now.rival.cards - drawn, now.rival, at)
  end
end

-- The page opens `at` once the cards are down, so a stage's band never covers one that flies.
local function play_page(document, at)
  local page, side = now.page, now.page_side
  if page == "strike" then
    battle_motion.strike(document, before, now, side, at)
  elseif page == "knockout" then
    battle_motion.fall(document, now, side, at)
  elseif page == "support_failed" then
    battle_motion.fizzle(document, side, at)
  elseif page == "stage" or page == "rival_turn" then
    living_table.answer("turn", page == "stage" and side or "rival", at)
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

local function has_attacks(board, who)
  return board.stage == "battle" and board[who].active ~= nil
end

-- A side's attacks come and go row by row, for a row's own opacity is the one that is drawn.
local function bring_attacks(document, who)
  local side = who == "you" and -AttacksStep or AttacksStep
  for slot = 0, 2 do
    local at = slot * 0.04
    pose.enter(document, who .. "-attack-" .. slot, 0.2, { x = side, opacity = 0 }, at)
  end
end

local function put_attacks_away(document, who)
  local attacks = document:get(who .. "-attacks")
  for slot = 0, 2 do
    local id = who .. "-attack-" .. slot
    local seen = document:get(id):has_class("passed") and PassedOpacity or 1
    pose.walk(document, id, {
      from = { x = pose.now(id).x, opacity = seen },
      done = function()
        attacks:set_class("hidden", not has_attacks(now, who))
      end,
    }, { { seconds = 0.2, ease = ease.both, opacity = 0 } })
  end
  attacks:set_class("hidden", false)
end

-- The attack a side chose steps towards the other's.
local function step_choice(document, who, still)
  local choosing = who == "you" and ui.setting("card_duel.button") == "attack"
  for slot = 0, 2 do
    local id = who .. "-attack-" .. slot
    local chosen = now.stage == "battle" and not choosing and now[who].choice == slot
    local x = chosen and (who == "you" and ChosenStep or -ChosenStep) or 0
    if still then
      pose.clear(document, id)
    elseif pose.now(id).x ~= x then
      local goal = { seconds = 0.2, ease = ease.out, x = x, opacity = 1 }
      if chosen then
        card_sounds.play("step")
      end
      pose.walk(document, id, { keep = chosen }, { goal })
    end
  end
end

local function move_attacks(document, still)
  for _, who in ipairs(Sides) do
    if still or has_attacks(before, who) == has_attacks(now, who) then
      step_choice(document, who, still)
    elseif has_attacks(now, who) then
      bring_attacks(document, who)
    else
      put_attacks_away(document, who)
    end
  end
end

-- The board as it is drawn now.
function table_motion.now()
  return now
end

function table_motion.cursor()
  return ui.setting("card_duel.spot") == "hand" and number("card_duel.spot.slot") or -1
end

-- The player's own cursor ticks; one that a move of the duel puts elsewhere does not.
local function tick_cursor()
  local was = spot
  spot = ui.setting("card_duel.spot") or ""
  if spot ~= "" then
    spot = spot .. number("card_duel.spot.slot")
  end
  if not changed and was ~= "" and spot ~= "" and spot ~= was then
    card_sounds.play("tick")
  end
end

function table_motion.play(document)
  local still = timeline.off()
  tick_cursor()
  if not changed or still then
    hand_fan.draw(document, now.hand, table_motion.cursor(), still)
    hand_fan.draw_rival(document, now.rival.cards, now.rival.back, still)
    if still then
      move_attacks(document, true)
    end
    return
  end
  changed = false
  travel.remember()
  hand_fan.draw_rival(document, now.rival.cards, now.rival.back)
  local at, down = 0, 0
  local laid = lay_supports(document)
  local starts = opening and before.page == "" and open_curtain(document) or nil
  for _, who in ipairs(Sides) do
    at = math.max(at, play_side(document, who, starts, laid))
  end
  opening = false
  down = math.max(down, timeline.ends())
  for _, who in ipairs(Sides) do
    change_creature(document, who, down)
  end
  play_draws(document, at)
  play_page(document, down)
  move_attacks(document)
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
