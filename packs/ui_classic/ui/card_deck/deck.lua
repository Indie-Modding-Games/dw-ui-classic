-- The right side of the deck builder: the deck with every card whole, its copies stacked, and what
-- it adds up to and lacks.

deck = {}

local Stacks = 30
local Left, Right, First = 18, 538, 82
local HeaderHeight, Between, Under = 24, 9, 14
local Levels, Types = 4, 5
local TypesRoom = 368
local FullEdge, Middle = "100% 50%", "50% 50%"

-- Where a kind's cards start, and the rows they take below `top`; returns the next free place.
local function draw_kind(document, from, count, top, columns)
  local across = (Right - Left + Between) / columns
  local width = across - Between
  local down = width * 1.36 + Under
  local cursor = board.text("area") == "deck" and board.number("stack.cursor") or -1
  for place = 0, count - 1 do
    local stack = from + place
    if stack < Stacks then
      local id, name = "stack-" .. stack, "stack." .. stack
      local copies = board.number(name .. ".copies")
      board.put(
        document,
        id,
        Left + place % columns * across,
        top + math.floor(place / columns) * down
      )
      board.card(document, id, name, {
        width = width,
        copies = copies,
        focused = stack == cursor,
        pill = "×" .. copies,
        lit = stack == cursor,
      })
    end
  end
  return top + math.ceil(count / columns) * down
end

local function draw_header(document, id, top, count)
  local shown = count > 0
  board.show(document, id, shown)
  if shown then
    board.put(document, id, Left, top)
    fit_text.fit(document:get(id .. "-name"), nil, 440)
    document:get(id .. "-count"):set_text(tostring(count))
  end
end

local function draw_stacks(document)
  local total = math.min(board.number("stack.count"), Stacks)
  local creatures = math.min(board.number("stack.creatures"), total)
  local columns = math.max(1, board.number("stack.columns"))
  draw_header(document, "creatures", First - HeaderHeight, board.number("creatures"))
  local top = creatures > 0 and draw_kind(document, 0, creatures, First, columns)
    or First - HeaderHeight
  draw_header(document, "support", top, board.number("support"))
  draw_kind(document, creatures, total - creatures, top + HeaderHeight, columns)
  for stack = total, Stacks - 1 do
    board.show(document, "stack-" .. stack, false)
  end
end

local function draw_sums(document)
  for level = 0, Levels - 1 do
    fit_text.fit(document:get("level-" .. level .. "-name"), nil, 114, Middle)
    local count = board.number("level." .. level)
    document:get("level-" .. level .. "-count"):set_text(tostring(count))
    document:get("level-" .. level):set_class("off", count == 0)
  end
  local ids, words = {}, {}
  for type = 0, Types - 1 do
    local count = board.number("type." .. type)
    ids[type + 1] = "type-" .. type .. "-text"
    words[type + 1] = t("card_duel.specialty." .. type) .. " " .. count
    document:get("type-" .. type):set_class("off", count == 0)
  end
  board.write_row(document, ids, words, TypesRoom)
end

-- What keeps the deck from a duel, or that nothing does.
local function draw_fault(document, in_use)
  local fault = board.text("fault")
  local words = board.say(fault == "" and "ready" or "fault." .. fault, {
    count = board.number("fault.count"),
    card = board.card_name(board.number("fault.card")),
  })
  board.write(document, "fault", words, Right - Left):set_class("ready", fault == "")
  local kept = fault ~= "" and in_use
  board.write(document, "fault-old", kept and board.say("old") or "", Right - Left)
end

function deck.draw(document)
  local cursor = board.number("deck.cursor")
  local in_use = cursor == board.number("deck.in_use")
  local total, size = board.number("total"), board.number("size")
  fit_text.cut(document:get("deck-name"), board.deck_name(cursor), 290)
  board.show(document, "deck-use", in_use)
  fit_text.fit(document:get("deck-use-text"), nil, 84, Middle)
  board.write(
    document,
    "deck-count",
    board.say("count", { count = total, size = size }),
    110,
    FullEdge
  )
  local share = math.min(100, total * 100 / math.max(1, size))
  document:get("deck-fill"):set_property("width", string.format("%.1f%%", share))
  document:get("deck"):set_class("ready", board.text("fault") == "")
  draw_stacks(document)
  draw_sums(document)
  draw_fault(document, in_use)
end
