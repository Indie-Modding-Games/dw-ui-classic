-- The shop of card packs (apps/game: card_market/CardMarketScreen.cpp, CardMarketSettings.cpp).
-- The game publishes the shop as the settings card_market.* and bumps card_market.revision at
-- each change (packages/content/packs/ui/contract/card_market.yaml lists them); the document only
-- draws them, one view at a time: rack.lua the packs, stock.lua how many are left, inside.lua a
-- pack up close and its odds, opening.lua the opening and what it gave, album.lua the spares and
-- the collection; market_motion.lua plays how they come and turn. Every button goes to the game as
-- card_market_action.

local Actions = {
  up = "up",
  down = "down",
  left = "left",
  right = "right",
  confirm = "confirm",
  cancel = "cancel",
  menu = "menu",
  card_look = "view",
  card_redraw = "all",
  tab_previous = "tab_previous",
  tab_next = "tab_next",
}

local Views =
  { "buy", "pack", "odds", "opening", "opened", "haul", "sell", "album", "card", "complete" }
local Stages = { "sealed", "torn", "backs", "shown" }
local Tabs = { "buy", "sell", "album" }
local OpenedViews = { "opened", "haul" }

local Draw = {
  buy = rack.draw,
  pack = inside.draw_pack,
  odds = inside.draw_odds,
  opened = opening.draw_opened,
  haul = opening.draw_haul,
  sell = album.draw_spares,
  album = album.draw,
  card = album.draw_card,
  complete = album.draw_complete,
}

-- The document's own buttons (document.rml).
function press(action)
  ui.send(commands.CardMarketAction, action)
end

local function draw_frame(document, view)
  local stage = document:get("stage")
  widgets.choose_class(stage, "show-", Views, view)
  local tabbed = false
  for index, tab in ipairs(Tabs) do
    document:get("tab-" .. index - 1):set_class("on", tab == view)
    tabbed = tabbed or tab == view
  end
  stage:set_class("tabbed", tabbed)
  widgets.show(document, "tab-0", not widgets.flag("exchange"))
  stage:set_class("plain", widgets.number("luck.ss_at") == 0)
  stage:set_class("won", widgets.number("duel_wins") > 0)
  document:get("tab-previous"):set_prompt("tab_previous")
  document:get("tab-next"):set_prompt("tab_next")
  document:get("money-bits-text"):set_text(widgets.thousands(widgets.number("money")))
  document:get("money-points-text"):set_text(widgets.thousands(widgets.number("points")))
  local step = view == "opening" and widgets.text("open.stage") or ""
  widgets.choose_class(stage, "stage-", Stages, step)
  -- The light keeps its colour while it goes out.
  if step ~= "" then
    widgets.choose_class(stage, "light-", widgets.RarityNumbers, widgets.number("open.light"))
  end
  return step
end

local function refresh(document)
  local view = widgets.text("view")
  local step = draw_frame(document, view)
  cards.begin()
  if view == "opening" then
    opening.draw(document, step)
  elseif Draw[view] then
    Draw[view](document)
  end
  cards.finish(document)
  rack.draw_note(document)
  rooms.fit(document, view)
end

function on_show(document)
  refresh(document)
  market_motion.open(document)
end

function on_setting(document, name)
  if name == "card_market.revision" then
    refresh(document)
    market_motion.follow(document)
  end
end

function on_language(document)
  refresh(document)
  market_motion.rest()
end

function on_device(document)
  refresh(document)
end

function on_tick(document, seconds)
  market_motion.tick(seconds)
  widgets.fit(document)
  fit_text.tick()
end

-- What a button asks for. While a pack opens, menu skips and card_redraw turns the cards; over what
-- it gave, menu puts the chosen card in the deck; anywhere else menu is the view's second button,
-- for on a pad card_redraw also turns the tabs.
local function asked(action)
  local view = widgets.text("view")
  if action == "menu" and lists.index_of(OpenedViews, view) then
    return "deck"
  end
  if view ~= "opening" and action == "menu" then
    return "all"
  end
  if action == "card_redraw" and lists.index_of(Tabs, view) then
    return nil
  end
  return Actions[action]
end

-- A click on a key at the foot does what the key does.
function press_hint(slot)
  local command = asked(widgets.hint_action(slot))
  if command then
    press(command)
  end
end

-- Every button is the game's: the document neither moves a focus nor closes by itself.
function on_action(_document, action)
  local command = asked(action)
  if command then
    press(command)
  end
  return true
end
