-- The card duel's table: the cloth, each side's portrait, piles, points, creature and attacks, and
-- the player's hand, from the settings under card_duel.side.<0 the player|1 the rival> and
-- card_duel.hand.<n>.

table_view = {}

local number = card_face.number
local TableWidth, TableHeight = 1280, 720
local Sides = { [0] = "you", [1] = "rival" }
local Prefixes = { you = "card_duel.side.0", rival = "card_duel.side.1" }
local Gems = 3
local AttackNameRoom = 84
local PileLayers = 10
local PointsCards = 3
local BelowCards = 2
local HintRows = { "play", "charge", "redraw", "deck", "look", "menu" }
local LifeWidth = 158.7
local LowLife, LastLife = 0.5, 0.25

-- Keeps the table as large as the window allows; a dark picture of it fills what is left over.
function table_view.fit(document)
  local width, height = screen_fit.room(document:get("scrim"))
  local scale = math.min(width / TableWidth, height / TableHeight)
  local transform = string.format("scale(%.4f)", scale)
  local board = document:get("table")
  if width > 0 and board:attribute("data-fit") ~= transform then
    board:set_attribute("data-fit", transform)
    board:set_property("transform", transform)
  end
end

function table_view.draw_cloth(document)
  local path = ui.setting("card_duel.table") or ""
  path = path ~= "" and path or "/ui/card_duel/table.png"
  local cover = "image(%s?downscale=smooth cover center center)"
  document:get("cloth"):set_property("decorator", cover:format(path))
  document:get("scrim"):set_property("decorator", cover:format(living_table.sides(path) or path))
  living_table.show(document, path)
end

local function show(document, id, shown)
  local element = document:get(id)
  element:set_class("hidden", not shown)
  return element
end

local function dp(value)
  return string.format("%.1fdp", value)
end

-- The deck's label ends where the discard's begins.
local function fit_deck_tag(document, who)
  local tag = document:get(who .. "-deck-tag")
  fit_text.fit(tag, nil, function()
    return document:get(who .. "-discard-tag"):rect() - tag:rect() - 3
  end)
end

-- A pile of `count` cards: its layers and its top card on them.
local function draw_pile(document, who, pile, count)
  local layers, x, y = places.layers(who, count)
  for layer = 0, PileLayers - 1 do
    show(document, who .. "-" .. pile .. "-layer-" .. layer, layer < layers)
  end
  local top = show(document, who .. "-" .. pile .. "-top", count > 0)
  top:set_property("left", dp(x))
  top:set_property("top", dp(y))
  document:get(who .. "-" .. pile .. "-count"):set_text(tostring(count))
  if pile == "deck" then
    fit_deck_tag(document, who)
  end
  return top
end

-- A side's discard with `face` on top of `count` cards.
function table_view.show_discard(document, who, face, count)
  card_face.show(document, who .. "-discard-top", face)
  draw_pile(document, who, "discard", count)
end

function table_view.draw_discard(document, who)
  local prefix = Prefixes[who]
  local top = card_face.read(prefix .. ".discard_top")
  table_view.show_discard(document, who, top, number(prefix .. ".discard"))
end

-- The last cards charged as points, the newest on top: the game counts them from the newest.
local function draw_points(document, who, prefix)
  local count = number(prefix .. ".points_card.count")
  local shown = math.min(PointsCards, count)
  for place = 0, PointsCards - 1 do
    local card = document:get(who .. "-points-" .. place)
    if place < shown then
      local from_newest = shown - 1 - place
      card_face.draw(document, who .. "-points-" .. place, prefix .. ".points_card." .. from_newest)
    else
      card:set_class("none", true)
    end
  end
  show(document, who .. "-points-tag", count > 0)
  document:get(who .. "-points-count"):set_text(tostring(number(prefix .. ".points")))
end

local function draw_duellist(document, side, who, prefix)
  local deck = number(prefix .. ".deck_id")
  local own = side == 0
  document
    :get(who .. "-name")
    :set_text(own and t("card_duel.you") or card_face.deck_owner(deck) or t("card_duel.rival"))
  document
    :get(who .. "-deck-name")
    :set_text(card_face.deck_name(deck) or (own and t("card_duel.deck.title") or ""))
  -- Without a portrait the back of the duellist's cards gives its emblem.
  local portrait = ui.setting(prefix .. ".portrait") or ""
  local face = document:get(who .. "-portrait")
  card_face.set_back(face, ui.setting(prefix .. ".back"))
  if portrait ~= "" then
    face:set_property("decorator", "image(" .. portrait .. "?downscale=smooth)")
  else
    face:remove_property("decorator")
  end
  for gem = 0, Gems - 1 do
    show(document, who .. "-gem-" .. gem, gem < number("card_duel.wins_needed")):set_class(
      "won",
      gem < number(prefix .. ".wins")
    )
  end
  document:get(who .. "-points"):set_text(tostring(number(prefix .. ".points")))
end

local function draw_life(document, who, prefix)
  local full = math.max(1, number(prefix .. ".hp_full"))
  local left = math.min(1, number(prefix .. ".hp") / full)
  local before = math.min(1, left + number(prefix .. ".hp_lost") / full)
  local bar = document:get(who .. "-life-left")
  bar:set_property("width", dp(LifeWidth * left))
  bar:set_class("low", left <= LowLife and left > LastLife)
  bar:set_class("last", left <= LastLife)
  document:get(who .. "-life-lost"):set_property("width", dp(LifeWidth * before))
end

local function draw_fighter(document, who, prefix, battle)
  local card, id = card_face.draw(document, who .. "-active", prefix .. ".active", prefix)
  show(document, who .. "-empty", id < 0):set_class(
    "mute",
    ui.setting("card_duel.stage") ~= "prepare"
  )
  show(document, who .. "-life", id >= 0)
  draw_life(document, who, prefix)
  for place = 0, BelowCards - 1 do
    show(document, who .. "-below-" .. place, id >= 0 and place < number(prefix .. ".below.count"))
  end
  local striking = ui.setting("card_duel.note.kind") == "strike"
    and ui.setting("card_duel.note.side") == who
  card:set_class("striking", striking)
  document:get(who .. "-fighter"):set_class("at-rest", id >= 0 and not timeline.off())
  show(document, who .. "-first", battle and id >= 0 and number(prefix .. ".first") == 1)
  local lost = number(prefix .. ".hp_lost")
  show(document, who .. "-damage", lost > 0):set_text("-" .. lost)
  return id
end

local function draw_attacks(document, who, prefix, id, battle)
  show(document, who .. "-attacks", battle and id >= 0)
  if not battle or id < 0 then
    return
  end
  local own = who == "you"
  local choosing = own and ui.setting("card_duel.button") == "attack"
  local chosen = number(prefix .. ".choice")
  local cross = number(prefix .. ".active.cross")
  for slot = 0, 2 do
    local base = who .. "-attack-" .. slot
    local row = document:get(base)
    local focused = choosing
      and ui.setting("card_duel.spot") == "attack"
      and number("card_duel.spot.slot") == slot
    row:set_class("focused", focused)
    row:set_class("chosen", not choosing and chosen == slot)
    row:set_class("passed", not choosing and chosen >= 0 and chosen ~= slot)
    local name = document:get(base .. "-name")
    card_face.fit(name, card_face.attack_name(id, slot), 11, 14)
    fit_text.fit(name, nil, AttackNameRoom, own and "0% 50%" or "100% 50%")
    local value = document:get(base .. "-value")
    local change = number(prefix .. ".attack." .. slot .. ".change")
    value:set_text(tostring(number(prefix .. ".attack." .. slot)))
    value:set_class("up", change > 0)
    value:set_class("down", change < 0)
    if own then
      show(document, base .. "-key", choosing):set_prompt("battle_slot_" .. slot + 1)
    end
  end
  show(document, who .. "-attack-2-cross", cross > 0):set_text(card_face.cross(cross))
end

local function draw_side(document, side, who, battle)
  local prefix = Prefixes[who]
  draw_duellist(document, side, who, prefix)
  local deck = draw_pile(document, who, "deck", number(prefix .. ".deck"))
  card_face.set_back(deck, ui.setting(prefix .. ".back"))
  if not travel.keeps(who .. "-discard") then
    table_view.draw_discard(document, who)
  end
  draw_points(document, who, prefix)
  local id = draw_fighter(document, who, prefix, battle)
  draw_attacks(document, who, prefix, id, battle)
  local _, played = card_face.draw(document, who .. "-played", prefix .. ".played")
  show(document, who .. "-support", played >= 0)
  if side == 0 then
    local offered = number("card_duel.can_draw_support") == 1
    deck:set_class("playable", offered)
    deck:set_class("focused", offered and ui.setting("card_duel.spot") == "deck")
  end
end

-- What a card of the hand has to say while it is under the cursor.
local function hand_mark(prefix)
  local divisor = number(prefix .. ".divisor")
  if ui.setting(prefix .. ".use") == "place" and divisor > 1 then
    return t("card_duel.mark.penalty", { value = divisor }), true
  elseif number(prefix .. ".evolvable") == 1 then
    return t("card_duel.mark.evolvable"), false
  end
  return "", false
end

function table_view.draw_hand(document)
  local cursor = table_motion.cursor()
  for slot = 0, 3 do
    local prefix = "card_duel.hand." .. slot
    local card = card_face.draw(document, "hand-" .. slot, prefix)
    local usable = number(prefix .. ".useful") == 1 or number(prefix .. ".charge") == 1
    card:set_class("playable", usable)
    card:set_class("dim", not usable)
    card:set_class("focused", slot == cursor)
    local text, bad = hand_mark(prefix)
    show(document, "hand-" .. slot .. "-mark", text ~= "" and slot == cursor):set_text(text)
    document:get("hand-" .. slot .. "-mark"):set_class("bad", bad)
  end
end

-- On a touch screen the letters and the rows are larger, and what can be done now looks like the
-- buttons it is.
local function draw_touch(document)
  local touch = touch_input.active()
  document:get("scrim"):set_class(touch_input.layout_class, touch)
  for _, name in ipairs(HintRows) do
    document:get("hint-" .. name):set_class("entry", touch)
  end
end

function table_view.draw(document)
  draw_touch(document)
  table_view.draw_cloth(document)
  local battle = ui.setting("card_duel.stage") == "battle"
  for side, who in pairs(Sides) do
    draw_side(document, side, who, battle)
  end
  table_view.draw_hand(document)
end
