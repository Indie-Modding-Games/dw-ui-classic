-- How many packs the shop has left today and when more come: the window by the rack, a line with a
-- pack up close, and the wait on an amount the shelf cannot give yet.

stock = {}

local Pips = 10

-- The packs of tomorrow, never past a full shelf.
local function coming()
  local size, left = widgets.number("shelf.size"), widgets.number("shelf.left")
  return math.min(widgets.number("shelf.per_day"), size - left)
end

local function words()
  local more = coming()
  return t("card_market.shelf.left", {
    count = widgets.number("shelf.left"),
    size = widgets.number("shelf.size"),
  }),
    t(more > 0 and "card_market.shelf.more" or "card_market.shelf.full", { count = more })
end

function stock.draw(document)
  local size = widgets.number("shelf.size")
  widgets.show(document, "stock", size > 0)
  if size == 0 then
    return
  end
  local left, more = words()
  document:get("stock-left"):set_text(left)
  document:get("stock-more"):set_text(more)
  local here, tomorrow = widgets.number("shelf.left"), widgets.number("shelf.left") + coming()
  local each = math.max(1, size / Pips)
  for pip = 0, Pips - 1 do
    local element = widgets.show(document, "stock-" .. pip, pip * each < size)
    element:set_class("on", pip * each < here)
    element:set_class("due-soon", pip * each >= here and pip * each < tomorrow)
  end
end

function stock.draw_line(document)
  local limited = widgets.number("shelf.size") > 0
  document:get("notes-stock"):set_text(limited and table.concat({ words() }, "  -  ") or "")
end

-- The days until the shelf can give this many packs; nothing when it can today.
function stock.wait(packs)
  local missing = packs - widgets.number("shelf.left")
  if widgets.number("shelf.size") == 0 or missing <= 0 then
    return nil
  end
  return math.ceil(missing / widgets.number("shelf.per_day"))
end
