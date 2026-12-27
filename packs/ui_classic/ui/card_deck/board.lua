-- What every part of the deck builder writes with: the numbers and texts of card_deck.*, whole
-- cards at a place and a size, and the texts squeezed into their room.

board = {}

local StageWidth, StageHeight = 1280, 720
local Specialties = 5
local places = {}

function board.setting(name)
  return ui.setting("card_deck." .. name)
end

function board.number(name)
  return card_face.number("card_deck." .. name)
end

function board.text(name)
  return board.setting(name) or ""
end

function board.flag(name)
  return board.setting(name) == true
end

function board.show(document, id, shown)
  local element = document:get(id)
  element:set_class("hidden", not shown)
  return element
end

-- Where a card was put in its window, and how wide it is.
function board.place(id)
  places[id] = places[id] or { left = 0, top = 0, width = 0 }
  return places[id]
end

function board.put(document, id, left, top)
  local at = board.place(id)
  at.left, at.top = left, top
  local element = document:get(id)
  element:set_property("left", string.format("%.1fdp", left))
  element:set_property("top", string.format("%.1fdp", top))
  return element
end

-- Writes a text squeezed into `room` dp; `origin` is the edge it is held by, the left one without.
function board.write(document, id, text, room, origin)
  local element = document:get(id)
  element:set_text(text)
  if room then
    fit_text.fit(element, nil, room, origin)
  end
  return element
end

local function width_of(document, id)
  local _, _, width = document:get(id):rect()
  return width
end

local rows = {}

-- Writes the texts of a row, squeezed all alike when together they take more than `room` dp.
function board.write_row(document, ids, texts, room)
  local written = table.concat(texts, "\n")
  if rows[ids[1]] == written then
    return
  end
  rows[ids[1]] = written
  local function share()
    local together = 0
    for _, id in ipairs(ids) do
      together = together + width_of(document, id)
    end
    local most = type(room) == "function" and room() or room
    return together > most and most / together or 1
  end
  for index, id in ipairs(ids) do
    local element = document:get(id)
    element:set_text(texts[index])
    fit_text.fit(element, nil, function()
      return width_of(document, id) * share()
    end, nil, true)
  end
end

-- One of the screen's own texts.
function board.say(key, values)
  return t("card_deck." .. key, values or {})
end

-- The name of a deck: its own, or its number.
function board.deck_name(deck)
  local name = board.text("deck." .. deck .. ".name")
  return name ~= "" and name or board.say("number", { number = deck + 1 })
end

function board.card_name(id)
  return card_face.name(id)
end

-- The colour of a type on a text.
function board.mark_type(element, type)
  for value = 0, Specialties - 1 do
    element:set_class("type-" .. value, value == type)
  end
end

-- Draws the card of card_deck.<name> whole at the place `id`, `width` dp wide (a card is ten of
-- its em wide), or puts the place away for none. A card the pack lacks shows its number.
-- `look` may give copies (the sheets behind it), pill and lit (the words at its foot), focused.
function board.card(document, id, name, look)
  local place = document:get(id)
  local card = board.number(name .. ".id")
  board.place(id).width = look.width
  place:set_class("hidden", false)
  place:set_property("font-size", string.format("%.2fdp", look.width / 10))
  local face = card_face.draw(document, id .. "-card", "card_deck." .. name)
  local lost = card_face.id("card_deck." .. name) < 0
  face:set_class("focused", look.focused == true)
  face:set_class("dim", board.number(name .. ".missing") > 0)
  place:set_class("focused", look.focused == true)
  place:set_class("sheets-1", (look.copies or 1) == 2)
  place:set_class("sheets-2", (look.copies or 1) > 2)
  board.show(document, id .. "-lost", lost):set_text(lost and tostring(card) or "")
  board.show(document, id .. "-pill", look.pill ~= nil):set_class("lit", look.lit == true)
  if look.pill then
    board.write(document, id .. "-pill-text", look.pill, look.room, "50% 50%")
  end
  return place
end

-- Keeps the stage as large as the window allows.
function board.fit(document)
  screen_fit.stage(document, StageWidth, StageHeight)
end
