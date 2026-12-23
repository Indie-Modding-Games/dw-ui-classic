-- The room of every text that a longer language or name would push into the next one: such a text
-- is squeezed (common/fit_text.lua), never cut.

rooms = {}

local Right = "100% 50%"
local Middle = "50% 50%"

-- Per view, the element, its room in dp and the edge the squeeze holds it by, the left one without.
local Views = {
  buy = {
    { "info-name", 198 },
    { "info-inside", 116 },
    { "info-missing", 116, Right },
    { "info-last", 88 },
    { "info-s-text", 184, Right },
    { "info-featured-name", 160 },
    { "info-featured-kind", 172 },
    { "stock-left", 286 },
    { "stock-more", 286 },
  },
  pack = {
    { "has-title", 380 },
    { "recent-title", 200 },
    { "recent-note", 182, Right },
    { "luck-title", 390 },
    { "luck-s-name", 130 },
    { "luck-s-text", 220, Right },
    { "luck-rises", 300, Middle },
    { "luck-card", 270 },
    { "luck-kind", 270 },
    { "notes-owned", 340 },
    { "notes-stock", 490, Middle },
    { "notes-spares", 370, Right },
  },
  odds = {
    { "odds-title", 600 },
    { "rules-title", 600 },
    { "odds-rule-0-text", 560 },
    { "odds-rule-1-text", 560 },
    { "odds-rule-2-text", 560 },
    { "odds-rule-3-text", 560 },
    { "curve-title", 550 },
    { "curve-note-0", 200, Right },
    { "curve-note-1", 280, Right },
    { "curve-note-2", 340, Right },
  },
  opened = {
    { "gave-title", 600 },
    { "gave-side", 600, Right },
    { "gave-left", 360 },
    { "gave-right", 480, Right },
  },
  haul = {
    { "gave-title", 600 },
    { "gave-side", 600, Right },
    { "gave-left", 380 },
    { "gave-right", 420, Right },
  },
  sell = {
    { "spares-title", 400 },
    { "spares-note", 390, Right },
    { "marked-title", 370 },
  },
  album = {
    { "page-title", 290 },
    { "page-count", 220, Right },
    { "goal-title", 220 },
    { "goal-steps", 260 },
    { "goal-note", 580, Right },
  },
}
for row = 0, 5 do
  table.insert(Views.odds, { "odds-row-" .. row .. "-name", 200 })
end
for step = 0, 3 do
  table.insert(
    Views.album,
    { "step-" .. step .. "-text", step == 3 and 150 or 240, step == 3 and Right or Middle }
  )
end
for amount = 0, 2 do
  table.insert(Views.buy, { "amount-" .. amount .. "-name", amount == 2 and 140 or 210 })
  table.insert(Views.buy, { "amount-" .. amount .. "-wait", 200, Right })
  table.insert(Views.pack, { "order-" .. amount .. "-name", 170 })
  table.insert(Views.pack, { "order-" .. amount .. "-wait", 255 })
end

function rooms.fit(document, view)
  for _, room in ipairs(Views[view] or {}) do
    local element = document:get(room[1])
    if element ~= nil then
      fit_text.fit(element, nil, room[2], room[3])
    end
  end
  fit_text.fit(document:get("top-title"), nil, 310)
  fit_text.fit(document:get("top-text"), nil, 310)
end
