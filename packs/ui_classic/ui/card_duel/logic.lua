-- The card duel (apps/game: card_duel/CardDuelScreen.cpp, CardDuelPresenter.cpp). The game
-- publishes the duel, or a deck, as the settings card_duel.* and bumps card_duel.revision once per
-- change (apps/docs/modules/game/card_duel.md lists them); the document only draws them.
-- table_view.lua draws the table, turn_view.lua the course of the turn and panels.lua what covers
-- them. Every button goes to the game as card_duel_action.

local Actions = {
  up = "up",
  down = "down",
  left = "left",
  right = "right",
  confirm = "confirm",
  cancel = "cancel",
  menu = "menu",
  card_look = "view",
  card_menu = "cancel",
  card_charge = "charge",
  card_redraw = "redraw",
  battle_slot_1 = "attack:0",
  battle_slot_2 = "attack:1",
  battle_slot_3 = "attack:2",
}

-- The document's own buttons (document.rml).
function press(action)
  ui.send(commands.CardDuelAction, action)
end

local function refresh(document)
  local view = ui.setting("card_duel.view") or "closed"
  if view == "duel" then
    table_view.draw(document)
    turn_view.draw(document)
  end
  if view ~= "closed" then
    panels.draw(document, view)
  end
end

function on_show(document)
  refresh(document)
end

function on_setting(document, name)
  if name == "card_duel.revision" then
    refresh(document)
  end
end

function on_language(document)
  refresh(document)
end

function on_device(document)
  refresh(document)
end

function on_tick(document, seconds)
  table_view.fit(document)
  turn_view.tick(seconds)
end

-- Every button is the game's: the document neither moves a focus nor closes by itself.
function on_action(_document, action)
  if Actions[action] ~= nil then
    press(Actions[action])
  end
  return true
end
