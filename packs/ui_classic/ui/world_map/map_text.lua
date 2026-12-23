-- What the world map's modules share: the game's settings (world_map.*) read as numbers, texts and
-- lists, and the elements of a list shown as far as it goes.

map_text = {}

map_text.Unknown = "???"

function map_text.number(name)
  return tonumber(ui.setting(name)) or 0
end

function map_text.whole(name)
  return math.floor(map_text.number(name))
end

function map_text.is(name)
  return ui.setting(name) == true
end

-- The text of a key. The original's map names are centred with spaces on its banner.
function map_text.of(key)
  if key == nil or key == "" then
    return ""
  end
  return (string.match(t(key), "^%s*(.-)%s*$"))
end

-- The text whose key a setting holds.
function map_text.behind(name)
  return map_text.of(ui.setting(name))
end

function map_text.name(name)
  local text = map_text.behind(name)
  return text ~= "" and text or map_text.Unknown
end

function map_text.counted(name, done, total)
  return t("world_map." .. name, { done = done, total = total })
end

function map_text.words(list)
  local words = {}
  for word in string.gmatch(list or "", "[^,]+") do
    words[#words + 1] = word
  end
  return words
end

function map_text.show(document, id, shown)
  local element = document:get(id)
  element:set_class("hidden", not shown)
  return element
end

-- Writes an element's text and hides it when there is none.
function map_text.write(document, id, text)
  local element = map_text.show(document, id, text ~= "")
  if text ~= "" then
    element:set_text(text)
  end
end

-- Shows the first `count` elements of a list of `slots` and draws each: draw(element, row).
function map_text.rows(document, prefix, slots, count, draw)
  for row = 0, slots - 1 do
    local element = map_text.show(document, prefix .. row, row < count)
    if row < count then
      draw(element, row)
    end
  end
end

-- An element with one of the classes of a family: the last one goes.
local worn = {}

function map_text.wear(element, id, class)
  if worn[id] ~= class then
    if worn[id] ~= nil then
      element:set_class(worn[id], false)
    end
    element:set_class(class, true)
    worn[id] = class
  end
end

function map_text.undress()
  worn = {}
end
