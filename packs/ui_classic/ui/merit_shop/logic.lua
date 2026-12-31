-- The merit exchange the story opens (shop/script_menu.c: openMeritShop). The game drives it
-- (apps/game/src/merit_shop_screen.cpp) and publishes it as settings, bumping merit_shop.revision
-- once per change: merit_shop.phase (greeting, choice, card_list, card_worth, card_choice,
-- item_list, item_choice, card_amount, item_amount), .list (cards, items or nothing), .speaker (the
-- keeper's name, a text key; empty on the player's choices), .player (the player's name, on the
-- choices), .line_key (what is said), .shopvar (the card's worth for the line's {shopvar}),
-- .choice, .points_shown, .points_key and .points (the points box), .total, .held (the rows that
-- hold a card or an item), .top and .cursor of the list, and merit_shop.row.<n>.name, .value (the
-- copies of a card, the price of an item), .rarity (-1 for none), .stuck, .icon and .icon_rect for
-- the six rows shown; with the bulk trades option,
-- merit_shop.amount.name, .value and .most for the "How many?" box. Every button goes to the game
-- as merit_shop_action.

local Rows = 6
-- renderItemMenuScrollBar: the track is 90 original pixels (3dp each).
local ThumbTrack = 270
-- The player's choices.
local ChoicePhases = { choice = true, card_choice = true, item_choice = true }

local number, text, lines_of = game_menu.number, game_menu.text, game_menu.lines_of

local function draw_list(document)
  local total = number("merit_shop.total")
  local top = number("merit_shop.top")
  for row = 0, Rows - 1 do
    local prefix, shown = game_menu.draw_row_name(document, "merit_shop", row)
    document:get("value-" .. row):set_text(shown and tostring(number(prefix .. "value")) or "")
    document:get("row-" .. row):set_class("stuck", shown and ui.setting(prefix .. "stuck") == true)
    game_menu.set_rarity(document:get("rarity-" .. row), shown and number(prefix .. "rarity") or -1)
    game_menu.draw_icon(document:get("icon-" .. row), prefix, shown)
  end
  -- State class "empty" on #window: no cards to trade; a skin may show #empty-note instead of
  -- the cursor.
  document:get("window"):set_class("empty", number("merit_shop.held") == 0)
  game_menu.mark_chosen(document, "row-", Rows, number("merit_shop.cursor"))
  document
    :get("cursor")
    :set_property("top", string.format("%ddp", 48 + 54 * number("merit_shop.cursor")))
  game_menu.draw_thumb(document:get("thumb"), total, top, Rows, ThumbTrack)
end

local function draw_talk(document, phase)
  local choice = ChoicePhases[phase] == true
  local speaker = choice and (ui.setting("merit_shop.player") or "") or text("merit_shop.speaker")
  game_menu.draw_speaker(document, speaker, choice)
  -- showTextbox writes SHOP_VARIABLE, the card's worth, for {shopvar}.
  local line = string.gsub(text("merit_shop.line_key"), "{shopvar}", function()
    return tostring(number("merit_shop.shopvar"))
  end)
  local selected = choice and number("merit_shop.choice") or nil
  game_menu.draw_talk_rows(document, lines_of(line), choice, selected)
end

-- renderShopBitsBox: the line's word on the first row, the points right-aligned on the second.
local function draw_points(document)
  local points = number("merit_shop.points")
  local key = ui.setting("merit_shop.points_key") or ""
  local line = key ~= "" and t(key, { merit = points }) or tostring(points)
  line = string.gsub(line, "{merit}", tostring(points))
  local label, value = string.match(line, "^(.-)%s*(%S+)$")
  document:get("points-label"):set_text(label or line)
  document:get("points-value"):set_text(value or "")
  document:get("points-box"):set_class("hidden", not ui.setting("merit_shop.points_shown"))
end

-- The bulk trades' box: how many copies of the card to give or items to take.
local function draw_amount(document, phase)
  local count = number("merit_shop.amount.value")
  local name = text("merit_shop.amount.name")
  local line = phase == "card_amount" and "bulk.give" or "bulk.get"
  document:get("amount-title"):set_text(t("bulk.how_many"))
  document:get("amount-name"):set_text(t(line, { count = count, item = name }))
  document:get("amount-most"):set_text(t("bulk.most", { most = number("merit_shop.amount.most") }))
  document:get("amount-value"):set_text(tostring(count))
end

local function refresh(document)
  local phase = ui.setting("merit_shop.phase") or "closed"
  local amount = phase == "card_amount" or phase == "item_amount"
  document:get("frame"):set_class("amount", amount)
  if amount then
    draw_amount(document, phase)
  end
  -- The talk only waits for the player to go on here (common/talk_wait.lua).
  talk_wait.draw(document, phase == "greeting")
  local list = ui.setting("merit_shop.list") or ""
  local frame = document:get("frame")
  frame:set_class("list-cards", list == "cards")
  frame:set_class("list-items", list == "items")
  if list ~= "" then
    draw_list(document)
  end
  draw_talk(document, phase)
  draw_points(document)
end

function on_show(document)
  game_taps.draw_steps(document)
  refresh(document)
end

function on_device(document)
  game_taps.draw_steps(document)
end

function on_tick(document)
  screen_fit.counter(document, "frame")
end

function on_setting(document, name)
  if name == "merit_shop.revision" then
    refresh(document)
  end
end

function on_language(document)
  refresh(document)
end

local ListPhases = { card_list = true, item_list = true }

local function phase_in(phases)
  return phases[ui.setting("merit_shop.phase")] == true
end

function row_tap(row)
  if phase_in(ListPhases) then
    game_taps.row(commands.MeritShopAction, "merit_shop", row, game_menu.number("merit_shop.top"))
  end
end

function list_wheel(event)
  event:stop()
  if phase_in(ListPhases) then
    game_taps.wheel(
      commands.MeritShopAction,
      "merit_shop",
      Rows,
      event,
      game_menu.number("merit_shop.top")
    )
  end
end

function answer_tap(answer)
  if phase_in(ChoicePhases) then
    game_taps.answer(commands.MeritShopAction, "merit_shop.choice", answer)
  end
end

function amount_step(step)
  ui.send(commands.MeritShopAction, step > 0 and "right" or "left")
end

function amount_wheel(event)
  event:stop()
  amount_step(event.wheel > 0 and -1 or 1)
end

-- Every button is the game's: the document neither moves a focus nor closes by itself.
function on_action(_document, action)
  ui.send(commands.MeritShopAction, action)
  return true
end
