-- Clicks, taps and the wheel on the lists the game moves by itself (common/game_menu.lua): each
-- turns into the buttons that take the cursor there. `list` is the settings prefix of the list:
-- .cursor is the row among those shown and .total how many there are. `top` is the first one shown,
-- for the lists longer than their box.

game_taps = {}

local function send(command, action, count)
  for _ = 1, count do
    ui.send(command, action)
  end
end

-- Moves the cursor a setting holds to a place; whether it was there already.
function game_taps.to(command, cursor, place, back, forward)
  local from = game_menu.number(cursor)
  send(command, place < from and back or forward, math.abs(place - from))
  return from == place
end

-- Takes the cursor of a list to a row; whether it was there already. Nothing on an empty row.
function game_taps.move(command, list, row, top)
  if row >= game_menu.number(list .. ".total") - (top or 0) then
    return false
  end
  return game_taps.to(command, list .. ".cursor", row, "up", "down")
end

-- The first tap on a row chooses it and the second one picks it.
function game_taps.row(command, list, row, top)
  if game_taps.move(command, list, row, top) then
    ui.send(command, "confirm")
  end
end

-- One of the answers under each other: chosen and confirmed at once.
function game_taps.answer(command, choice, answer)
  game_taps.to(command, choice, answer, "up", "down")
  ui.send(command, "confirm")
end

-- The yes (left) or no (right) of a box: chosen and confirmed at once.
function game_taps.side(command, side)
  ui.send(command, side)
  ui.send(command, "confirm")
end

local last_turn = ""

-- The wheel scrolls the list a row at a time: the cursor goes to the edge first. Turns that come
-- before the game has answered find the same place, and by then the cursor is at the edge.
function game_taps.wheel(command, list, rows, event, top)
  top = top or 0
  local down = event.wheel > 0
  local cursor = game_menu.number(list .. ".cursor")
  local total = game_menu.number(list .. ".total")
  if top + cursor == (down and total - 1 or 0) then
    return
  end
  local more = top > 0
  if down then
    more = top + rows < total
  end
  local turn = table.concat({ list, cursor, top, tostring(down) }, ":")
  local count = 1
  if more and turn ~= last_turn then
    count = down and rows - cursor or cursor + 1
  end
  last_turn = turn
  send(command, down and "down" or "up", count)
end

-- The buttons beside an amount box, which only a finger needs (common/touch_input.lua).
function game_taps.draw_steps(document)
  document:get("amount-steps"):set_class("hidden", not touch_input.active())
end
