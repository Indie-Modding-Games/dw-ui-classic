-- The 52 cards of the pack shop: each view says where its cards go and how they look, and
-- the rest are put away. A card is ten of its em wide (../card_duel/cards.rcss).

cards = {}

local Pool = 52
local Labels = 12
-- The least width, in dp, at which a card's numbers can be read.
local ReadableWidth = 74
local shown = 0
local labels = 0
local spots = {}
local leaving = {}

local function prefix_of(slot)
  return "card_market.card." .. slot
end

function cards.count()
  return math.min(widgets.number("card.count"), Pool)
end

function cards.cursor()
  return widgets.number("card.cursor")
end

function cards.figure(slot, name)
  return card_face.number(prefix_of(slot) .. "." .. name)
end

function cards.flag(slot, name)
  return ui.setting(prefix_of(slot) .. "." .. name) == true
end

function cards.is_classic(slot)
  return ui.setting(prefix_of(slot) .. ".kind") == "classic"
end

function cards.name(slot)
  local original = ui.setting(prefix_of(slot) .. ".name") or ""
  if original ~= "" then
    return t(original)
  end
  return card_face.name(card_face.id(prefix_of(slot)))
end

local function dp(value)
  return string.format("%.1fdp", value)
end

-- One of the original's cards, whose picture is the whole card.
local function draw_classic(document, id, prefix)
  local picture = ui.setting(prefix .. ".picture") or ""
  document
    :get(id .. "-art")
    :set_property("decorator", "image(" .. picture .. "?downscale=smooth contain)")
  document:get(id .. "-blank"):set_text("")
end

-- Draws the card of a slot of the settings at a place, `width` dp wide; `look` may give turn (in
-- degrees), rim (the rarity whose light it stands in), down (face down, showing `back`), lacking,
-- behind, focused, plain (no badge) and layer.
function cards.place(document, slot, left, top, width, look)
  local id = "card-" .. slot
  local element = card_face.draw(document, id, prefix_of(slot))
  local rarity = cards.figure(slot, "rarity")
  if cards.is_classic(slot) then
    draw_classic(document, id, prefix_of(slot))
  end
  element:set_class("none", false)
  element:set_property("left", dp(left))
  element:set_property("top", dp(top))
  element:set_property("font-size", dp(width / 10))
  element:set_property("z-index", tostring(look.layer or 1))
  spots[slot] = { left = left, top = top, width = width, turn = look.turn or 0 }
  pose.lean(document, id, look.turn or 0)
  element:set_class("tiny", width < ReadableWidth)
  element:set_class("classic", cards.is_classic(slot))
  element:set_class("shiny", look.down == nil and cards.flag(slot, "shiny"))
  element:set_class("down", look.down ~= nil)
  element:set_class("lacking", look.lacking == true)
  element:set_class("behind", look.behind == true)
  element:set_class("focused", look.focused == true)
  widgets.choose_class(element, "rim-", widgets.RarityNumbers, look.rim)
  widgets.choose_class(element, "back-", album.Backs, look.down)
  local badge = widgets.show(document, id .. "-badge", not look.plain)
  widgets.choose_class(badge, "rarity-", widgets.RarityNumbers, rarity)
  shown = math.max(shown, slot + 1)
end

-- Where a card of the view was put: left, top, width and its angle.
function cards.spot(slot)
  return spots[slot]
end

function cards.is_drawn(slot)
  return spots[slot] ~= nil
end

function cards.shown()
  return shown
end

function cards.labels()
  return labels
end

-- Shows a card's back, or its face again without one.
function cards.turn(document, slot, back)
  local element = document:get("card-" .. slot)
  element:set_class("down", back ~= nil)
  element:set_class("shiny", back == nil and cards.flag(slot, "shiny"))
  widgets.choose_class(element, "back-", album.Backs, back)
end

-- A few words under a card, `kind` one of new, have, spare, shiny, box and sell.
local Kinds = { "new", "have", "spare", "box", "sell" }

function cards.label(document, left, top, width, kind, text)
  local id = "label-" .. labels
  local element = widgets.show(document, id, true)
  labels = labels + 1
  widgets.choose_class(element, "", Kinds, kind)
  element:set_class("on", false)
  element:set_property("left", dp(left))
  element:set_property("top", dp(top))
  element:set_property("width", dp(width))
  document:get(id .. "-text"):set_text(text)
  return element, id
end

-- A card that the view no longer has is still seen as it was while it is `on` its way out.
function cards.leave(document, slot, on)
  leaving[slot] = on or nil
  document:get("card-" .. slot):set_class("none", spots[slot] == nil and not on)
end

-- Around the drawing of a view: puts away what it did not place.
function cards.begin()
  spots = {}
  shown = 0
  labels = 0
end

function cards.finish(document)
  for slot = 0, Pool - 1 do
    local away = spots[slot] == nil and not leaving[slot]
    document:get("card-" .. slot):set_class("none", away)
  end
  for slot = labels, Labels - 1 do
    widgets.show(document, "label-" .. slot, false)
  end
end
