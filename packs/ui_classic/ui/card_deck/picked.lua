-- The chosen card: whole, with its points, its attacks and what it does, and the cards of the
-- collection that go well with it, each with why.

picked = {}

local Pairs = 3
local Width, PairWidth, PairAcross = 100, 72, 86
local PairLeft, PairTop = 424, 28
-- The text is as wide as the pairs that are not there leave it.
local TextWidth = 284
local Middle = "50% 50%"
local page = nil

local function points(value)
  return t("card_duel.points", { value = value })
end

local function draw_creature(document, known)
  local type = board.number("picked.specialty")
  local words = t("card_duel.specialty." .. type)
    .. " · "
    .. t("card_duel.level." .. board.number("picked.level"))
  board.mark_type(board.write(document, "chosen-kind", words, 250), known and type or -1)
  document:get("fact-0-value"):set_text(tostring(board.number("picked.hp")))
  document:get("fact-1-value"):set_text(points(board.number("picked.cost")))
  document:get("fact-2-value"):set_text(points(board.number("picked.points")))
  fit_text.fit(document:get("facts"), nil, 250)
  for slot = 0, 2 do
    document
      :get("attack-" .. slot .. "-value")
      :set_text(tostring(board.number("picked.attack." .. slot)))
  end
  local cross = card_face.cross(board.number("picked.cross"))
  board.write(document, "cross", cross, 284)
  document:get("picked"):set_class("crossed", cross ~= "")
end

-- With less than three pairs they stand to the right, and the title keeps the room of two.
local function pairs_shift(count)
  return count > 0 and math.min(Pairs - count, 1) * PairAcross or 0
end

-- Down to the skin's frame.
local function text_room()
  local _, top = page:get("chosen-text"):rect()
  local _, bottom = page:get("chosen-end"):rect()
  return bottom - top
end

local function write_text(document, text)
  page = document
  local count = board.number("pair.count")
  local width = count > 0 and TextWidth + pairs_shift(count) or 528
  document:get("chosen-text"):set_property("width", width .. "dp")
  fit_text.wrap(document:get("chosen-words"), text, text_room)
end

local function draw_card(document)
  local id = board.number("picked.id")
  local known = card_face.id("card_deck.picked") >= 0
  local kind = known and board.text("picked.kind") or ""
  local creature = kind == "creature"
  board.card(document, "chosen", "picked", { width = Width })
  board.write(document, "chosen-name", board.card_name(id), 260)
  board.show(document, "facts", creature)
  board.show(document, "attacks", creature)
  board.show(document, "cross", creature)
  document:get("picked"):set_class("words", not creature)
  document:get("picked"):set_class("crossed", false)
  if creature then
    draw_creature(document, known)
  else
    local words = known and t("card_duel.kind." .. kind) or ""
    board.mark_type(board.write(document, "chosen-kind", words, 250), -1)
  end
  local missing = board.number("picked.missing")
  local text = known and card_face.text(id) or board.say("unknown")
  if kind == "evolve" and text == "" then
    text = t("card_duel.effect." .. board.number("picked.effect"))
  end
  if known and missing > 0 then
    text = board.say("lacking", { count = missing }) .. ". " .. text
  end
  write_text(document, text)
end

local function draw_pairs(document, count)
  board.show(document, "pairs-title", count > 0)
  local shift = pairs_shift(count)
  document:get("pairs-title"):set_property("left", PairLeft + shift .. "dp")
  fit_text.fit(document:get("pairs-title"), nil, 246 - shift)
  for slot = 0, Pairs - 1 do
    local id = "pair-" .. slot
    local shown = slot < count
    board.show(document, id, shown)
    board.show(document, "reason-" .. slot, shown)
    if shown then
      local left = PairLeft + shift + slot * PairAcross
      board.put(document, id, left, PairTop)
      board.card(document, id, "pair." .. slot, { width = PairWidth })
      board.put(document, "reason-" .. slot, left - 5, PairTop + 99)
      local reason = board.say("reason." .. board.text("pair." .. slot .. ".reason"))
      board.write(document, "reason-" .. slot .. "-text", reason, 82, Middle)
    end
  end
end

function picked.draw(document)
  local any = board.flag("picked")
  document:get("picked"):set_class("empty", not any)
  if any then
    draw_card(document)
  end
  draw_pairs(document, any and board.number("pair.count") or 0)
end
