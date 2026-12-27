-- The first screen of a mode that starts outside the field (modes/<id>/mode.yaml `entry`,
-- apps/docs/modules/game/modes.md): the card expansion's hub, its mode's name over two rows of
-- buttons: a quick duel against the computer, the lesson, How to play and the deck (all
-- card_duel_hub_action, which open the card_duel screen) and quitting. Without the card pack
-- (card_duel_hub.cards false) only quitting is on and a line says why.

local Buttons = { "duel", "lesson", "help", "deck", "quit" }
local Quit = #Buttons
-- Where up and down go from each button.
local Across = { 4, 4, 5, 1, 3 }
local focus = 1

local function has_cards()
  return ui.setting("card_duel_hub.cards") == true
end

-- The lesson for who never played, else the duel.
local function first_button()
  if not has_cards() then
    return Quit
  end
  return ui.setting("card_duel_hub.new") == true and 2 or 1
end

local function refresh(document)
  local mode = ui.setting("entry.mode") or ""
  document:get("title"):set_text(mode ~= "" and t("modes." .. mode .. "_name") or "")
  local cards = has_cards()
  document:get("detail"):set_class("hidden", cards)
  for place = 1, Quit - 1 do
    document:get(Buttons[place]):set_class("disabled", not cards)
  end
  if not cards then
    focus = first_button()
  end
  document:get("prompt-confirm"):set_prompt("confirm")
  document:get("prompt-cancel"):set_prompt("cancel")
end

-- Only on showing: taking the focus brings the document to the front, over a duel in play.
local function focus_button(document)
  document:get(Buttons[focus]):focus()
end

function hub_action(action)
  if has_cards() then
    ui.send(commands.CardDuelHubAction, action)
  end
end

function quit_game()
  ui.send(commands.Quit)
end

function on_show(document)
  focus = first_button()
  refresh(document)
  focus_button(document)
end

function on_setting(document, name)
  if name == "card_duel_hub.cards" then
    refresh(document)
    focus_button(document)
  end
end

function on_language(document)
  refresh(document)
end

function on_device(document)
  refresh(document)
end

function on_tick(document)
  screen_fit.apply(document, document:get("panel"))
end

local function move(document, step)
  local low = has_cards() and 1 or Quit
  focus = low + (focus - low + step) % (Quit - low + 1)
  focus_button(document)
end

local function cross(document)
  focus = has_cards() and Across[focus] or Quit
  focus_button(document)
end

function on_action(document, action)
  if action == "up" or action == "down" then
    cross(document)
  elseif action == "left" then
    move(document, -1)
  elseif action == "right" then
    move(document, 1)
  elseif action == "confirm" then
    if Buttons[focus] == "quit" then
      quit_game()
    else
      hub_action(Buttons[focus])
    end
  elseif action == "cancel" then
    quit_game()
  end
  return true
end
