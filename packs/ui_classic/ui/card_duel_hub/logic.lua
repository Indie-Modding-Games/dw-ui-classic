-- The first screen of a mode that starts outside the field (modes/<id>/mode.yaml `entry`,
-- apps/docs/modules/game/modes.md): the card expansion's hub, its mode's name over three buttons, a
-- quick duel against the computer, the starter deck card by card (both card_duel_hub_action, which
-- open the card_duel screen) and quitting. Without the card pack (card_duel_hub.cards false) the
-- two first are off and a line says why.

local Buttons = { "duel", "deck", "quit" }
local focus = 1

local function has_cards()
  return ui.setting("card_duel_hub.cards") == true
end

local function first_button()
  return has_cards() and 1 or 3
end

local function refresh(document)
  local mode = ui.setting("entry.mode") or ""
  document:get("title"):set_text(mode ~= "" and t("modes." .. mode .. "_name") or "")
  local cards = has_cards()
  document:get("detail"):set_class("hidden", cards)
  document:get("duel"):set_class("disabled", not cards)
  document:get("deck"):set_class("disabled", not cards)
  if not cards and focus < 3 then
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
  local low = first_button()
  focus = focus + step
  if focus < low then
    focus = 3
  elseif focus > 3 then
    focus = low
  end
  focus_button(document)
end

function on_action(document, action)
  if action == "up" or action == "left" then
    move(document, -1)
  elseif action == "down" or action == "right" then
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
