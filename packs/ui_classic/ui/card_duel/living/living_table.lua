-- The table under the cards moves and answers what happens on it. A table's scene
-- (living/tables/<table>.lua) lists its pieces and how each kind moves. They lie over the table's
-- own picture, which stays whole: with the cards' movement off, for a table without a scene and
-- when its atlas is not there, that picture is all there is. It also stands in while the sheets of
-- the atlas load, one at a time, so that no frame waits for all of them.

living_table = {}
living_tables = {}

local Slots = 202
local LampSpots = 24
local LampSpot = 64
local TouchApart = 1
local TouchFeels = 85
local Cell = 80
local Middle = 332
local Dp = 1280 / 1920
local SheetsApart = 3
local scene, shown = nil, nil
local clock, touched_at = 0, 0

local function clear(document)
  for slot = 0, Slots - 1 do
    document:get("piece-" .. slot):set_class("none", true)
  end
  for slot = 0, LampSpots - 1 do
    document:get("lamp-" .. slot):set_class("none", true)
  end
  living_specks.clear(document)
  living_events.clear()
  living_figures.clear()
  document:get("living"):set_class("loading", false)
end

local function by_name(rows)
  local named = {}
  for _, row in ipairs(rows) do
    named[row[1]] = row
  end
  return named
end

-- Three numbers of its own, from -1 to 1, the same every time.
local function dice_of(number)
  local dice = {}
  for one = 1, 3 do
    dice[one] = 2 * ((number * (0.618 + 0.137 * one) + 0.31 * one) % 1) - 1
  end
  return dice
end

local function add_piece(document, place, row, kind)
  local piece = {
    element = document:get("piece-" .. place - 1),
    row = row,
    kind = kind,
    x = (row[6] + row[8]) * Dp,
    y = (row[7] + row[9]) * Dp,
    lamp = row.lamp,
    feels = kind and kind.reach or TouchFeels,
    dice = dice_of(row.up ~= nil and row.lamp or place),
  }
  living_pieces.dress(piece.element, scene, row)
  piece.element:set_class("asleep", kind == nil or kind.asleep == true)
  scene.pieces[place] = piece
  if row.number and not row.of then
    scene.leaders[row[1] .. row.number] = piece
  end
  scene.veils = math.max(scene.veils, (row.frame or -1) + 1)
  if not kind then
    living_pieces.put(piece, {})
  end
end

-- A sheet loads when something shows it for the first time. Each has its own drawn frame. The tick
-- that shows the scene must also move all its pieces: until then only its ground has a place.
local function load_sheets()
  scene.loading = scene.loading + 1
  local sheet = scene.loading // SheetsApart
  if scene.loading % SheetsApart ~= 0 then
    return
  end
  if sheet == #scene.sheets then
    living_figures.ready()
  end
  if sheet <= #scene.sheets then
    living_pieces.show_sheet(scene.loader, scene, sheet)
  else
    scene.loading = nil
    scene.root:set_class("loading", false)
  end
end

local function build(document, name, folder)
  local data = living_tables[name]
  scene = {
    path = folder .. data.atlas,
    sheets = data.sheets,
    loader = document:get("living-sheet"),
    root = document:get("living"),
    loading = 0,
    airs = data.airs or {},
    lamps = data.lamps or {},
    specks = by_name(data.specks),
    pieces = {},
    leaders = {},
    veils = 0,
    flow = 0,
    turn = 0,
    gone = 6,
  }
  for _, row in ipairs(data.pieces) do
    if living_figures.wants(row) then
      local figure = living_figures.of(row)
      add_piece(
        document,
        #scene.pieces + 1,
        figure or row,
        not figure and data.kinds[row[1]] or nil
      )
    end
  end
  for number, lamp in ipairs(scene.lamps) do
    local spot = document:get("lamp-" .. number - 1)
    spot:set_property("left", lamp[1] - LampSpot / 2 .. "dp")
    spot:set_property("top", lamp[2] - LampSpot / 2 .. "dp")
    spot:set_class("none", false)
  end
  scene.root:set_class("loading", true)
end

-- A new document has nothing on it yet.
function living_table.open()
  scene, shown = nil, nil
end

local function table_of(path)
  return path:match("^(.*/)([%w_]+)%.?%w*$")
end

-- The dark, blurred picture beside the table whose picture is `path`, in a window wider than it.
function living_table.sides(path)
  local _, name = table_of(path)
  return living_tables[name] and "/ui/card_duel/living/sides/" .. name .. ".webp"
end

-- Shows the scene of the table whose picture is `path`, or none.
function living_table.show(document, path)
  local folder, name = table_of(path)
  local wanted = name and living_tables[name] and not timeline.off() and path or ""
  if wanted == shown then
    return
  end
  shown, scene, clock, touched_at = wanted, nil, 0, -TouchApart
  clear(document)
  if wanted ~= "" then
    build(document, name, folder)
  end
end

local function add(kind, who, touched)
  if scene and not scene.loading then
    living_specks.answer(scene, living_events.add(kind, who, clock, touched))
  end
end

-- Tells the table what happens to the side `who`, `at` seconds from now.
function living_table.answer(kind, who, at)
  if not scene then
    return
  end
  living_figures.answer(kind, who, at or 0)
  timeline.add({
    key = "#table-" .. kind .. who,
    at = at or 0,
    seconds = 0,
    passes = true,
    step = function() end,
    done = function()
      add(kind, who)
    end,
  })
end

local function touch(touched)
  if clock - touched_at >= TouchApart then
    touched_at = clock
    living_figures.touch(touched)
    add("touch", touched.y > Middle and "you" or "rival", touched)
  end
end

-- The finger or the mouse on a piece of the table (document.rml).
function living_table.touch_piece(slot)
  local piece = scene and scene.pieces[slot + 1]
  if piece then
    touch({ x = piece.x, y = piece.y, piece = piece })
  end
end

function living_table.touch_lamp(slot)
  local lamp = scene and scene.lamps[slot + 1]
  if lamp then
    touch({ x = lamp[1], y = lamp[2], lamp = slot + 1 })
  end
end

-- Where there is none of them the ground answers, by cells.
function living_table.touch_ground(column, row)
  if scene then
    touch({ x = (column + 0.5) * Cell, y = (row + 0.5) * Cell })
  end
end

-- Moving a piece is the dearest part of the table, so after a first time for all a piece moves
-- every second time, what only sways every third, and every sixth while nothing pushes it.
-- `gone` is how many times went by since the last drawn frame.
local function move_pieces(gone)
  for place, piece in ipairs(scene.pieces) do
    local kind = piece.kind
    local every = kind and kind.move == "sway" and (piece.calm and 6 or 3) or 2
    if kind and (place + scene.turn) % every < gone then
      living_moves[kind.move](piece, kind, clock, scene)
    end
  end
end

function living_table.tick(seconds)
  if not scene then
    return
  end
  local drawn = ui.frames() ~= scene.frame
  scene.frame = ui.frames()
  if scene.loading and drawn then
    load_sheets()
  end
  if scene.loading then
    return
  end
  local step = seconds / timeline.pace()
  clock = clock + step
  living_events.forget(clock)
  scene.flow = scene.flow + step * living_lights.pace(clock)
  scene.turn, scene.gone = (scene.turn + 1) % 6, scene.gone + 1
  if drawn then
    move_pieces(scene.gone)
    living_specks.tick(scene, clock, scene.gone)
    scene.gone = 0
  end
end
