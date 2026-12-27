-- The card duel's cards (cards.rcss): a face from the settings the game publishes under a prefix
-- (card_duel.hand.<n>, card_duel.side.<n>.active, card_duel.deck.<n>, card_duel.detail: .card,
-- .kind, .picture, .level, .specialty, .hp, .points, .cost, .attack.<k>, .cross, .effect), its
-- names from the card pack's own text (duel_cards) or plain words when the pack has none, and its
-- picture from the pack, else its number.

card_face = {}

function card_face.number(name)
  local value = ui.setting(name)
  value = type(value) == "number" and value or tonumber(value) or 0
  return math.tointeger(value) or math.floor(value)
end

-- The pack's inline icons (apps/docs/formats/card-duel.md, card texts), which the text catalog
-- leaves as {name:value} or (name:value): an attack's sign, a colour and a level as words, a line
-- break as a space, and the rest dropped.
local function plain_text(text, words)
  text = text:gsub("[%({](%a+):(%w)[%)}]", words)
  text = text:gsub("[%({]br[%)}]", " ")
  text = text:gsub("%(%a+:[^)]*%)", ""):gsub("{%a+:[^}]*}", "")
  return (text:gsub("%s+", " "):gsub("^%s+", ""):gsub("%s+$", ""))
end

local function player_words(name, value)
  if name == "attack" or name == "specialty" then
    return t("card_duel." .. name .. "." .. value)
  end
end

-- What a card does is written whole in one language: a pack's sentence is in English, and so are
-- the words of its icons whatever the player's language.
local English = {
  attack = { ["0"] = "Circle", ["1"] = "Triangle", ["2"] = "Cross" },
  specialty = { ["0"] = "Red", ["1"] = "Blue", ["2"] = "Green", ["3"] = "Black", ["4"] = "Yellow" },
  level = { ["3"] = "Level 1", a = "Armor", ["4"] = "Level 2", ["5"] = "Level 3" },
}

local function english_words(name, value)
  return English[name] and English[name][value]
end

local function pack_text(table_key, id, words)
  local key = string.format("duel_cards.%s.%04d", table_key, id)
  local text = t(key)
  -- "None" is how the card game's own table says a card has no text.
  if text == nil or text == "" or text == key or text == "None" then
    return nil
  end
  return plain_text(text, words or player_words)
end

function card_face.name(id)
  return pack_text("card_name", id) or t("card_duel.card_number", { number = id })
end

function card_face.attack_name(id, slot)
  return pack_text("card_attack_" .. slot, id) or t("card_duel.attack." .. slot)
end

function card_face.text(id)
  local text = pack_text("card_text", id, english_words) or ""
  -- "Level is Level 3" and "a Level Armor" already name the level.
  return (text:gsub("(Levels? %a%a%a? ?)Level (%d)", "%1%2"):gsub("(Level )Level (%d)", "%1%2"))
end

-- The id of the card under a prefix, -1 for none.
function card_face.id(prefix)
  local id = ui.setting(prefix .. ".card")
  return tonumber(id) or -1
end

-- The name of a deck and of whoever plays it, from the pack; nil when it has none.
function card_face.deck_name(id)
  return id >= 0 and pack_text("deck_name", id) or nil
end

function card_face.deck_owner(id)
  return id >= 0 and pack_text("deck_owner", id) or nil
end

local function length(text)
  return (utf8 and utf8.len(text)) or #text
end

-- Sets a text with a fixed width: past `limit` characters it takes the class tight (smaller), and
-- past `most` it breaks at the space nearest its middle and takes the class long (two lines).
function card_face.fit(element, text, limit, most)
  local count = length(text)
  local split = nil
  if count > most then
    for at in text:gmatch("() ") do
      if split == nil or math.abs(at - #text / 2) < math.abs(split - #text / 2) then
        split = at
      end
    end
  end
  element:set_text(split and (text:sub(1, split - 1) .. "\n" .. text:sub(split + 1)) or text)
  element:set_class("long", split ~= nil)
  element:set_class("tight", split == nil and count > limit)
end

-- What a creature's cross attack does besides its damage, by the pack's number, or empty: 2 to 4
-- and 5 to 7 name an attack of the other side's, 11 on a colour.
local CrossWords = { [1] = "first", [8] = "crash", [9] = "eat_up", [10] = "void" }
local ZeroCross, CounterCross, TripleCross = 2, 5, 11
local Attacks = 3

function card_face.cross(effect)
  local function attack(first)
    return { attack = t("card_duel.attack." .. effect - first) }
  end
  if effect <= 0 then
    return ""
  elseif CrossWords[effect] ~= nil then
    return t("card_duel.cross." .. CrossWords[effect])
  elseif effect >= TripleCross then
    return t("card_duel.cross.triple", {
      colour = t("card_duel.specialty." .. effect - TripleCross),
    })
  elseif effect < ZeroCross + Attacks then
    return t("card_duel.cross.zero", attack(ZeroCross))
  end
  return t("card_duel.cross.counter", attack(CounterCross))
end

local Backs = { "book", "snowflake", "flame", "leaf", "moon", "gear", "sun", "infinity" }

-- The back an element shows, by the name of the duellist's.
function card_face.set_back(element, back)
  for _, name in ipairs(Backs) do
    element:set_class("back-" .. name, name == back)
  end
end

local Specialties = 5

function card_face.mark_specialty(element, specialty)
  for value = 0, Specialties - 1 do
    element:set_class("spec-" .. value, specialty == value)
  end
end

-- The disc's small pictures are drawn large by the texture upscaler; both kinds shrink smoothly.
local function picture_of(path)
  local query = path:find("/large/", 1, true) and "?palette=0&upscale=smooth&downscale=smooth"
    or "?downscale=smooth"
  return "image(" .. path .. query .. " cover 50% 32%)"
end

local function draw_picture(document, element_id, face)
  local art = document:get(element_id .. "-art")
  if face.picture ~= "" then
    art:set_property("decorator", picture_of(face.picture))
  else
    art:remove_property("decorator")
  end
  document:get(element_id .. "-blank"):set_text(face.picture == "" and tostring(face.id) or "")
end

-- What a card under a prefix shows, or nil for none, to draw it now or once it has moved on.
-- `fighter` has the values a creature has on the field (hp and attack.<k>) instead of its card's.
function card_face.read(prefix, fighter)
  local id = card_face.id(prefix)
  if id < 0 then
    return nil
  end
  local values = fighter or prefix
  local face = {
    id = id,
    kind = ui.setting(prefix .. ".kind") or "",
    picture = ui.setting(prefix .. ".picture") or "",
    specialty = card_face.number(prefix .. ".specialty"),
    level = card_face.number(prefix .. ".level"),
    hp = card_face.number(values .. ".hp"),
    attacks = {},
  }
  for slot = 0, Attacks - 1 do
    face.attacks[slot] = card_face.number(values .. ".attack." .. slot)
  end
  return face
end

-- Draws a card that was read, or none, and returns its element.
function card_face.show(document, element_id, face)
  local element = document:get(element_id)
  element:set_class("none", face == nil)
  if face == nil then
    return element
  end
  local creature = face.kind == "creature"
  element:set_class("kind-option", face.kind == "option")
  element:set_class("kind-evolve", face.kind == "evolve")
  card_face.mark_specialty(element, creature and face.specialty or -1)
  draw_picture(document, element_id, face)
  card_face.fit(document:get(element_id .. "-name"), card_face.name(face.id), 18, 24)
  if not creature then
    document:get(element_id .. "-level"):set_text("")
    document:get(element_id .. "-kind"):set_text(t("card_duel.kind." .. face.kind))
    return element
  end
  document:get(element_id .. "-level"):set_text(t("card_duel.level_short." .. face.level))
  document:get(element_id .. "-hp"):set_text(tostring(face.hp))
  for slot = 0, Attacks - 1 do
    local shown = document:get(element_id .. "-value-" .. slot)
    shown:set_text(tostring(face.attacks[slot]))
    shown:set_class("wide", face.attacks[slot] > 999)
  end
  return element
end

-- Draws the card under a prefix, or none, and returns the element and the card's id.
function card_face.draw(document, element_id, prefix, fighter)
  local face = card_face.read(prefix, fighter)
  return card_face.show(document, element_id, face), face and face.id or -1
end
