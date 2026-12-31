-- The card duel (apps/game: card_duel/CardDuelScreen.cpp, CardDuelPresenter.cpp). The game
-- publishes the duel, or a deck, as the settings card_duel.* and bumps card_duel.revision once per
-- change (apps/docs/modules/game/card_duel.md lists them); the document only draws them.
-- table_view.lua draws the table, turn_view.lua the course of the turn, lesson_view.lua the lesson,
-- guide_view.lua How to play, panels.lua what else covers them, motion/ what moves and living/ the
-- table under it all, which moves too. Every button
-- goes to the game as card_duel_action.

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

-- What only lands the cards when some are moving: the next press acts.
local function only_lands(action)
  return action == "confirm"
    or action == "cancel"
    or action == "next"
    or action:find("^card:") ~= nil
    or action:find("^look:") ~= nil
end

-- The document's own buttons (document.rml).
function press(action)
  local moving = timeline.busy()
  if moving then
    timeline.finish()
  end
  if not (moving and only_lands(action)) then
    covers.looked = action:find("^look:") and action or covers.looked
    ui.send(commands.CardDuelAction, action)
  end
end

-- A press anywhere puts the large card away, but for these two.
function turn_card(event, way)
  event:stop()
  press(way)
end

local menu_asked = false

-- The menu's words are on the lesson's box, whose own press comes right after and is not one.
function open_menu()
  menu_asked = true
  press("cancel")
end

-- A press on the lesson's box or on the dark reads on; what has to be done is done on the table.
function read_on()
  if menu_asked then
    menu_asked = false
  elseif ui.setting("card_duel.lesson.do") == "read" then
    press("confirm")
  end
end

-- A page of How to play, from its list.
function turn_guide(document, page)
  guide_view.turn(document, page + 1)
end

-- The mouse over a card of the hand, -1 when it leaves.
function point(document, slot)
  hand_fan.point(document, slot)
end

local function refresh(document)
  local view = ui.setting("card_duel.view") or "closed"
  if view == "duel" then
    table_motion.begin(document)
    table_view.draw(document)
    turn_view.draw(document)
    lesson_view.draw(document)
    table_motion.play(document)
  end
  if view ~= "closed" then
    panels.draw(document, view)
  end
end

function on_show(document)
  ui.report("card_duel.fingers", "own")
  card_sounds.open()
  table_motion.open()
  living_table.open()
  covers.open()
  refresh(document)
  if ui.setting("card_duel.view") == "duel" then
    ui.send(commands.CardDuelAction, "guide_ready")
  end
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
  local counts = timeline.counted(seconds)
  timeline.tick(counts)
  living_table.tick(counts)
  turn_view.tick(document, counts)
  fit_text.tick()
end

-- Every button is the game's: the document neither moves a focus nor closes by itself.
function on_action(document, action)
  if Actions[action] ~= nil and not guide_view.takes(document, Actions[action]) then
    press(Actions[action])
  end
  return true
end
