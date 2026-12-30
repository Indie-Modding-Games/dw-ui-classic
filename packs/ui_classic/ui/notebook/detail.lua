-- The chosen entry: its name, its place, the big drawing and the hints written so far.

detail = { settling = 0 }

local SettleTicks = 6

local Kinds = { "pen", "ink", "col", "col" }

local function words_of(text)
  local parts = {}
  if text:find(" ", 1, true) then
    for word in text:gmatch("%s*%S+") do
      parts[#parts + 1] = word
    end
  else
    for _, code in utf8.codes(text) do
      parts[#parts + 1] = utf8.char(code)
    end
  end
  return parts
end

local function draw_notes(document, entry)
  for note = 1, notebook.Notes do
    local row = document:get("note-" .. note)
    local text = entry.notes[note]
    local ask = notebook.hints and text == nil and note == entry.level + 1
    row:set_class("told", text ~= nil)
    row:set_class("ask-more", ask)
    document:get("words-" .. note):set_text(text or ask and notebook.ask or "")
  end
end

-- How far the pencil goes with the writing.
local function follow(document, words, share)
  local pencil = document:get("pencil")
  local rests = share <= 0 or share >= 1
  pencil:set_class("moving", not rests)
  if rests or detail.unit == nil then
    return
  end
  local page_x, page_y = document:get("page"):rect()
  local x, y, _, height = words:rect()
  local across = (x - page_x) / detail.unit + 40 + (share * 5 % 1) * 420
  local down = (y - page_y + height) / detail.unit - 6 + math.sin(share * 60) * 4
  pencil:set_property("left", string.format("%.2frem", across / 20))
  pencil:set_property("top", string.format("%.2frem", down / 20))
  pencil:set_property("transform", "rotate(-24deg)")
end

local function write(document, note, waits)
  local element = document:get("words-" .. note)
  local parts = words_of(element:text())
  local shown = nil
  motion.run("writing", waits, 0.5 + #parts * 0.06, function(share)
    element:set_property("opacity", share > 0 and "1" or "0")
    local count = share > 0 and math.ceil(#parts * share) or #parts
    if count ~= shown then
      shown = count
      element:set_text(table.concat(parts, "", 1, count))
    end
    follow(document, element, share)
  end, function()
    return detail.settling > 0
  end)
end

-- `rooms` are the design's, in the page's units (designs.lua).
function detail.draw(document, entry, rooms)
  local page = document:get("page")
  page:set_class("nothing", entry.level == 0)
  page:set_class("placed", entry.place ~= nil)
  page:set_class("finished", entry.level == notebook.Done)
  writing.put(document, "name", notebook.name_of(entry), rooms.name)
  writing.put(document, "place", entry.place or t("notebook.unknown_place"), rooms.name)
  document:get("seal"):set_text(notebook.stamp)
  entries.show(document:get("scene"), entry.place and entries.picture(entry, "acu"), "fill")
  local kind = Kinds[entry.level]
  entries.show(document:get("drawing"), kind and entries.picture(entry, kind))
  entries.show(document:get("was-drawing"), nil)
  draw_notes(document, entry)
  detail.rooms, detail.share, detail.measured = rooms, 1, nil
  detail.settling = SettleTicks
  document:get("notes"):remove_property("font-size")
end

-- Smaller letters until the notes are no taller than their room. A slow machine lays out once in
-- many ticks, so it goes on for as long as the page is open.
function detail.tick(document)
  if detail.unit == nil or detail.rooms == nil then
    return
  end
  detail.settling = detail.settling - 1
  local notes = document:get("notes")
  local _, _, _, height = notes:rect()
  if height > detail.rooms.notes * detail.unit and height ~= detail.measured then
    detail.measured = height
    detail.settling = SettleTicks
    detail.share = detail.share * 0.95
    notes:set_property("font-size", string.format("%.3frem", detail.rooms.letters * detail.share))
  end
end

function detail.reveal(document, entry, before, waits)
  local was = Kinds[before]
  local now = Kinds[entry.level]
  if was ~= now then
    entries.show(document:get("was-drawing"), was and entries.picture(entry, was))
    motion.fade(document:get("drawing"), waits + 0.3, 1.1)
  end
  if before < 2 and entry.place ~= nil then
    motion.fade(document:get("scene"), waits, 0.8)
    motion.fade(document:get("place"), waits, 0.5)
  end
  if before < 3 and entry.name ~= nil then
    motion.fade(document:get("name"), waits + 0.5, 0.5)
  end
  if entry.level == notebook.Done then
    motion.hit(document:get("seal"), waits + 0.7, -7)
  elseif entry.notes[entry.level] ~= nil then
    write(document, entry.level, waits + 0.6)
  end
end
