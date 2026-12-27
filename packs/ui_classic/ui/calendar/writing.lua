-- The page's texts and pictures. A text longer than its room is drawn narrower: `room` is in the
-- page's units and what is written is measured once it is laid out.

writing = {}

local MeasureTicks = 60
-- A line's height and a heading's, in letters (structure.rcss).
local LineHeight, HeadingHeight = 1.5, 1.2
local rooms = {}
local wholes = {}
local ticks = 0

function writing.put(document, id, text, room)
  local element = document:get(id)
  element:set_text(text)
  if room ~= nil then
    rooms[id] = { text = text, room = room }
    ticks = MeasureTicks
  elseif rooms[id] ~= nil then
    rooms[id] = nil
    element:set_property("transform", "none")
  end
end

-- A row that takes more than its room, from its first element to its last, is drawn smaller.
function writing.whole(id, first, last, room)
  wholes[id] = { first = first, last = last, room = room }
end

function writing.show(document, id, shown)
  document:get(id):set_class("hidden", not shown)
end

-- One cell of a sheet of pictures.
function writing.picture(document, id, cell, sheet)
  local column, row = cell % sheet.columns, cell // sheet.columns
  document:get(id):set_attribute(
    "rect",
    string.format(
      "%d %d %d %d",
      column * sheet.width,
      row * sheet.height,
      sheet.width,
      sheet.height
    )
  )
end

function writing.measure()
  ticks = MeasureTicks
end

local function squeeze(element, entry, share, across_only)
  local squeezed = share < 1
      and string.format("scale(%.4f, %.4f)", share, across_only and 1 or share)
    or "none"
  if entry.squeezed ~= squeezed then
    entry.squeezed = squeezed
    element:set_property("transform", squeezed)
  end
end

-- `unit` is how many dp one unit of the page takes.
function writing.tick(document, unit)
  for id, entry in pairs(wholes) do
    local element = document:get(id)
    local left = document:get(entry.first):rect()
    local right, _, across = document:get(entry.last):rect()
    local width = right + across - left
    if width > 0 then
      squeeze(element, entry, entry.room * unit / width, false)
    end
  end
  if ticks <= 0 then
    return
  end
  ticks = ticks - 1
  for id, entry in pairs(rooms) do
    local element = document:get(id)
    local _, _, _, height = element:rect()
    local letter = height / (element:has_class("heading") and HeadingHeight or LineHeight)
    local width = element:text_width(entry.text) * letter
    if width > 0 then
      squeeze(element, entry, entry.room * unit / width, true)
    end
  end
end
