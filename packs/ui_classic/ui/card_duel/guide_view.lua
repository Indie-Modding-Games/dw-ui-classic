-- How to play (card_duel.view "guide", or card_duel.guide over a duel): eight pages turned here,
-- drawn with the cards the game gives as card_duel.guide.<n>: a creature, the one it evolves into,
-- a rival's and an option.

guide_view = {}

local number = card_face.number
local Pages = { "goal", "table", "card", "turn", "evolve", "attack", "support", "end" }
local Cards = 4
local BarWidth = 190
-- The room of a tab's name and of an attack's, in dp.
local TabRoom, AttackRoom = 258, 126
local Steps = { up = -1, left = -1, down = 1, right = 1 }
local page = 1

local function draw_facts(document)
  local card = "card_duel.guide.1"
  local function points(name)
    return t("card_duel.points", { value = number(card .. name) })
  end
  document:get("guide-level"):set_text(
    t("card_duel.level." .. number(card .. ".level"))
      .. " · "
      .. t("card_duel.specialty." .. number(card .. ".specialty"))
  )
  document:get("guide-hp"):set_text(tostring(number(card .. ".hp")))
  document:get("guide-cost"):set_text(points(".cost"))
  document:get("guide-worth"):set_text(points(".points"))
  document:get("guide-needs"):set_text(tostring(number(card .. ".cost")))
  local most = math.max(1, number(card .. ".attack.0"))
  for slot = 0, 2 do
    local power = number(card .. ".attack." .. slot)
    document:get("guide-power-" .. slot):set_text(tostring(power))
    document
      :get("guide-bar-" .. slot)
      :set_property("width", math.min(1, power / most) * BarWidth .. "dp")
  end
end

local function draw_page(document)
  local guide = document:get("guide")
  for place, name in ipairs(Pages) do
    guide:set_class("on-" .. name, place == page)
    document:get("guide-tab-" .. place - 1):set_class("focused", place == page)
  end
  local words = "card_duel.guide." .. Pages[page]
  document:get("guide-heading"):set_text(t(words .. ".title"))
  document:get("guide-text"):set_text(t(words .. ".body"))
  document:get("guide-count"):set_text(page .. "/" .. #Pages)
end

function guide_view.shown()
  return ui.setting("card_duel.view") == "guide" or number("card_duel.guide") == 1
end

function guide_view.draw(document)
  local shown = guide_view.shown()
  local guide = document:get("guide")
  if shown and guide:has_class("hidden") then
    page = 1
  end
  guide:set_class("hidden", not shown)
  if not shown then
    return false
  end
  for card = 0, Cards - 1 do
    card_face.draw(document, "guide-card-" .. card, "card_duel.guide." .. card)
  end
  for place, name in ipairs(Pages) do
    local words = document:get("guide-tab-" .. place - 1 .. "-name")
    words:set_text(t("card_duel.guide." .. name .. ".title"))
    fit_text.fit(words, nil, TabRoom)
  end
  for slot = 0, 2 do
    fit_text.fit(document:get("guide-attack-" .. slot), nil, AttackRoom)
  end
  draw_facts(document)
  draw_page(document)
  document:get("guide-up-key"):set_prompt("nav_up")
  document:get("guide-down-key"):set_prompt("nav_down")
  key_pair.show_once(document, "guide-down-key", "nav_up", "nav_down")
  document:get("guide-close-key"):set_prompt("card_menu")
  return true
end

function guide_view.turn(document, to)
  page = (to - 1) % #Pages + 1
  draw_page(document)
end

-- Whether the guide took the action: the arrows turn its pages, confirm turns to the next.
function guide_view.takes(document, action)
  if not guide_view.shown() or action == "cancel" then
    return false
  end
  guide_view.turn(document, page + (action == "confirm" and 1 or Steps[action] or 0))
  return true
end
