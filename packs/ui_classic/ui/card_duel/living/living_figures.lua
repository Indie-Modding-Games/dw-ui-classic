-- The two creatures of a living table, live: where the game draws one (card_duel.side.<n>.figure)
-- its picture takes the place of the painted piece, and the game hears what happens on the table so
-- that both act it out.

living_figures = {}

local Sides = { you = 0, rival = 1 }
local Dp = 1280 / 1920
-- A live creature starts its attack this long before its card does.
local Windup = 0.3
local live = {}
local told = false

local function setting(side, name)
  return ui.setting("card_duel.side." .. Sides[side] .. name)
end

local function send(event, side, seconds)
  local ahead = math.floor(seconds * timeline.pace() * 1000 + 0.5)
  ui.send(commands.CardDuelAction, string.format("figure:%s:%s:%d", event, side, ahead))
end

function living_figures.clear()
  live = {}
end

-- A `behind` row has what the painted creature and its shadow hide: for a live one only.
function living_figures.wants(row)
  return row[1] ~= "behind" or (setting(row.side, ".figure") or "") ~= ""
end

-- The live picture that stands in for a row of the table; nil when the row stays.
function living_figures.of(row)
  local texture = row[1] == "figure" and setting(row.side, ".figure") or ""
  if texture == "" then
    return nil
  end
  live[row.side] = row
  local left, top = setting(row.side, ".figure.left"), setting(row.side, ".figure.top")
  local width, height = setting(row.side, ".figure.width"), setting(row.side, ".figure.height")
  return { "figure", 0, 0, width, height, left, top, 0, 0, texture = texture }
end

function living_figures.ready()
  if next(live) then
    ui.send(commands.CardDuelAction, "figures_ready")
  end
end

function living_figures.windup()
  return next(live) and Windup or 0
end

-- The knockout that ends the duel is already the win, which comes too late for the figures: the box
-- of the end covers the table soon after. Any other win is only a point.
function living_figures.answer(event, side, seconds)
  if not live[side] then
    return
  end
  local needed = ui.setting("card_duel.wins_needed")
  local other = side == "you" and "rival" or "you"
  if event == "knockout" and setting(other, ".wins") + 1 >= needed then
    event, side, told = "win", other, true
  elseif event == "win" and told then
    told = false
    return
  elseif event == "win" and setting(side, ".wins") < needed then
    event = "point"
  end
  send(event, side, seconds)
end

function living_figures.touch(at)
  for side, row in pairs(live) do
    local x, y = at.x / Dp - row[6], at.y / Dp - row[7]
    if x >= 0 and y >= 0 and x <= row[4] and y <= row[5] then
      send("touch", side, 0)
    end
  end
end
