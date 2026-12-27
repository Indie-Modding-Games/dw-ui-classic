-- The deck builder (apps/game: card_deck/CardDeckScreen.cpp, CardDeckSettings.cpp). The game
-- publishes it as the settings card_deck.* and bumps card_deck.revision at each change
-- (packages/content/packs/ui/contract/card_deck.yaml lists them); the document only draws them:
-- collection.lua the cards owned, picked.lua the chosen one, deck.lua the deck, windows.lua what
-- opens over them and deck_motion.lua how the cards move. Every button goes to the game as
-- card_deck_action.

local Actions = {
  up = "up",
  down = "down",
  left = "left",
  right = "right",
  confirm = "confirm",
  cancel = "cancel",
  card_menu = "cancel",
  tab_previous = "deck_previous",
  tab_next = "deck_next",
  deck_remove = "remove",
  deck_side = "side",
  deck_filters = "filters",
  deck_complete = "complete",
  deck_rename = "rename",
  deck_menu = "menu",
  deck_page_previous = "page_previous",
  deck_page_next = "page_next",
}

function press(action)
  ui.send(commands.CardDeckAction, action)
end

-- A ready name goes with its words, for the game does not know them.
local function row_action(row)
  if board.text("dialog") == "name" and row > 0 then
    return "name:" .. windows.ready_name(row)
  end
  return "row:" .. row
end

function press_row(row)
  press(row_action(row))
end

function press_tab(tab)
  press(collection.press_tab(tab))
end

function press_hint(slot)
  local action = windows.hint_action(slot)
  if action == "confirm" and board.text("dialog") ~= "none" then
    action = row_action(board.number("dialog.cursor"))
  end
  if action then
    press(action)
  end
end

function turn_page(_document, event)
  if event.wheel ~= 0 then
    press(event.wheel > 0 and "page_next" or "page_previous")
  end
end

local function refresh(document)
  collection.draw(document)
  picked.draw(document)
  deck.draw(document)
  windows.draw(document)
  windows.draw_note(document)
  windows.draw_hints(document)
end

function on_show(document)
  refresh(document)
  deck_motion.open(document)
end

function on_setting(document, name)
  if name == "card_deck.revision" and board.flag("open") then
    refresh(document)
    deck_motion.follow(document)
  end
end

function on_language(document)
  refresh(document)
  deck_motion.rest(document)
end

function on_device(document)
  refresh(document)
end

function on_tick(document, seconds)
  deck_motion.tick(seconds)
  board.fit(document)
  fit_text.tick()
end

-- While a name is typed, a keyboard's cancel, which Backspace is too, takes a letter off, and
-- Escape leaves; a pad's cancel leaves.
local function asked(action)
  if board.text("dialog") == "name" then
    if action == "cancel" and ui.device() ~= "gamepad" then
      return "erase"
    elseif action == "confirm" then
      local row = board.number("dialog.cursor")
      return row > 0 and row_action(row) or "confirm"
    end
  end
  return Actions[action]
end

function on_action(_document, action)
  local command = asked(action)
  if command then
    press(command)
  end
  return true
end
