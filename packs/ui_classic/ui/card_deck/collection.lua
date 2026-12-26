-- The left side of the deck builder: the decks' tabs, the filters, and the cards owned that pass
-- them, two rows of five at a time.

collection = {}

local Decks = 3
local Columns, Shown = 5, 10
local Width, Across, Down = 118, 132, 198
local Left, Top = 6, 10
local TrackHeight = 304
local OrderFilter = 7
local Types = 5
local TabsWidth, KeysWidth, TabEdges = 446, 98, 24
local FiltersRoom = 480

-- The room of a tab's name: an even share, and what the shorter names leave of theirs.
local function tab_room(document, tab)
  local shown = math.min(board.number("deck.count") + 1, board.number("deck.most"), Decks)
  local keys = board.number("deck.count") > 1 and KeysWidth or 0
  local even = (TabsWidth - keys) / shown - TabEdges
  local left, longer = 0, 0
  for other = 0, shown - 1 do
    local _, _, width = document:get("tab-" .. other .. "-text"):rect()
    left = left + math.max(0, even - width)
    longer = longer + (width > even and 1 or 0)
  end
  local _, _, own = document:get("tab-" .. tab .. "-text"):rect()
  return own > even and even + left / longer or even
end

local function draw_tabs(document)
  local count = board.number("deck.count")
  local most = math.min(board.number("deck.most"), Decks)
  for tab = 0, Decks - 1 do
    local element =
      board.show(document, "tab-" .. tab, tab < count or (tab == count and tab < most))
    local added = tab >= count
    element:set_class("on", tab == board.number("deck.cursor"))
    element:set_class("off", added)
    element:set_class("used", not added and tab == board.number("deck.in_use"))
    local name = added and "+ " .. board.say("new") or board.deck_name(tab)
    fit_text.cut(document:get("tab-" .. tab .. "-text"), name, function()
      return tab_room(document, tab)
    end)
  end
  board.show(document, "deck-previous", count > 1)
  board.show(document, "deck-next", count > 1)
  key_cap.draw(document, "deck-previous", "tab_previous")
  key_cap.draw(document, "deck-next", "tab_next")
end

-- The last tab makes a deck while there is room for one.
function collection.press_tab(tab)
  return tab < board.number("deck.count") and "deck:" .. tab or "new"
end

local function filter_word(filter)
  if filter < Types then
    return t("card_duel.specialty." .. filter), board.flag("filter.type." .. filter)
  elseif filter == Types then
    return board.say("options"), board.flag("filter.support")
  elseif filter < OrderFilter then
    local level = board.number("filter.level")
    return level < 0 and board.say("all_levels") or t("card_duel.level." .. level), level >= 0
  end
  return board.say("order." .. board.text("filter.order")), false
end

local function draw_filters(document)
  local chosen = board.text("area") == "filters" and board.number("filter.cursor") or -1
  local ids, words = {}, {}
  for filter = 0, OrderFilter do
    local word, on = filter_word(filter)
    ids[filter + 1], words[filter + 1] = "filter-" .. filter .. "-text", word
    local element = document:get("filter-" .. filter)
    element:set_class("on", on)
    element:set_class("chosen", filter == chosen)
  end
  board.write_row(document, ids, words, FiltersRoom)
end

local function draw_pages(document, first, total)
  board.show(document, "pages", total > Shown)
  document:get("page-previous"):set_class("off", first == 0)
  document:get("page-next"):set_class("off", first + Shown >= total)
  if total > Shown then
    local rows = math.ceil(total / Columns)
    local height = math.max(20, TrackHeight * 2 / rows)
    local thumb = document:get("thumb")
    local travelled = (first / Columns) / math.max(1, rows - 2)
    thumb:set_property("height", string.format("%.1fdp", height))
    thumb:set_property("top", string.format("%.1fdp", (TrackHeight - height) * travelled))
  end
end

function collection.draw(document)
  draw_tabs(document)
  draw_filters(document)
  local first, total = board.number("cards.first"), board.number("cards.total")
  local shown = board.number("cards.shown")
  local chosen = board.text("area") == "cards" and board.number("cards.cursor") or -1
  board.show(document, "nothing", total == 0)
  local range = total > 0
      and board.say("range", { first = first + 1, last = first + shown, total = total })
    or ""
  board.write(document, "range", range, 236)
  for slot = 0, Shown - 1 do
    local id = "owned-" .. slot
    if slot < shown then
      local copies = board.number("card." .. slot .. ".copies")
      local usable = board.number("card." .. slot .. ".usable")
      board.put(
        document,
        id,
        Left + slot % Columns * Across,
        Top + math.floor(slot / Columns) * Down
      )
      board.card(document, id, "card." .. slot, {
        width = Width,
        focused = slot == chosen,
        pill = board.say("in_deck", { count = copies, most = usable }),
        lit = copies >= usable,
        room = 112,
      })
    else
      board.show(document, id, false)
    end
  end
  draw_pages(document, first, total)
end
