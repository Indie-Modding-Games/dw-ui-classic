-- How each design opens and passes from an entry to another.

designs = {}

local Names = { "book", "board", "map" }
local Turn = 0.34

local function leaf(document, forward)
  if forward then
    motion.leaf(document, "leaf-front", "shade-front", 0, Turn, 0, -90)
    motion.leaf(document, "leaf-back", "shade-back", Turn, Turn, 90, 0)
  else
    motion.leaf(document, "leaf-back", "shade-back", 0, Turn, 0, 90)
    motion.leaf(document, "leaf-front", "shade-front", Turn, Turn, -90, 0)
  end
end

local function open_book(document)
  local left, list = document:get("left-page"), document:get("list")
  motion.run("left-side", Turn * 2.4, 0.05, function(share)
    left:set_class("hidden", share < 1)
    list:set_class("hidden", share < 1)
  end)
  motion.leaf(document, "cover", nil, 0, Turn * 1.4, 0, -90)
  motion.leaf(document, "leaf-back", "shade-back", Turn * 1.4, Turn, 90, 0)
end

local function drop(document, id, waits)
  local element = document:get(id)
  motion.run(id .. "-drop", waits, 0.35, function(share)
    if share >= 1 then
      element:remove_property("margin-top")
      element:remove_property("opacity")
    else
      element:set_property("margin-top", string.format("%.2frem", (share - 1) * 8))
      element:set_property("opacity", string.format("%.3f", math.min(1, share * 2)))
    end
  end)
end

local function open_board(document)
  drop(document, "goal-photo", 0)
  for slot = 0, notebook.Slots - 1 do
    drop(document, "slot-" .. slot, 0.25 + slot * 0.1)
  end
  motion.fade(document:get("yarn-back"), 0.95, 0.4)
  motion.fade(document:get("yarn-front"), 1.05, 0.4)
end

local function open_map(document)
  local chart, list = document:get("chart"), document:get("list")
  local left, right = document:get("roll-left"), document:get("roll-right")
  motion.run("unroll", 0, 0.9, function(share)
    local over = share >= 1
    left:set_class("moving", not over)
    right:set_class("moving", not over)
    list:set_class("hidden", not over)
    if over then
      chart:remove_property("width")
    else
      local edge = 60 + 1310 * share
      chart:set_property("width", string.format("%.2frem", edge / 20))
      left:set_property("left", string.format("%.2frem", (10 - 130 * share) / 20))
      right:set_property("left", string.format("%.2frem", (edge - 60) / 20))
    end
  end)
  motion.fade(document:get("card"), 0.6, 0.4)
end

function designs.now()
  local style = ui.setting("notebook_style")
  for _, name in ipairs(Names) do
    if name == style then
      return name
    end
  end
  return Names[1]
end

function designs.apply(document, design)
  local page = document:get("page")
  for _, name in ipairs(Names) do
    page:set_class(name, name == design)
  end
  document:get("screen"):set_class("wooden", design ~= "board")
  local desk = ({ book = "book_desk", board = "board", map = "map_desk" })[design]
  entries.show(document:get("desk"), entries.Art .. desk .. ".webp?downscale=smooth", "fill")
end

function designs.open(document, design)
  if design == "book" then
    open_book(document)
  elseif design == "board" then
    open_board(document)
  else
    open_map(document)
  end
end

-- How long the new entry takes to be there.
function designs.turn(document, design, forward)
  if design == "book" and not motion.still then
    leaf(document, forward)
    return Turn
  end
  motion.fade(document:get("detail"), 0, 0.25)
  return 0
end

-- The room of the chosen entry's name and place, and of its notes, in the page's units.
designs.Rooms = {
  book = { title = 740, need = 690, name = 740, notes = 310, letters = 1.75 },
  board = { title = 420, need = 330, name = 480, notes = 226, letters = 1.55 },
  map = { title = 740, need = 380, name = 440, notes = 440, letters = 1.55 },
}
