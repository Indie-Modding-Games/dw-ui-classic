-- The thirty slabs: which are gone by, today's, the chosen one, and each day's cups.

slabs = {}

local Days = 30
local Columns = 6
local Pictures = "/ui/calendar/art/%s.webp?downscale=smooth"
local Sheet = { columns = 10, width = 192, height = 162 }
local PastSheet = { columns = Columns, width = 249, height = 201 }
local TodaySheet = { columns = Columns, width = 267, height = 219 }
local Emblems = 2
local Letters = { "D", "C", "B", "A", "S" }
local Seasons = { spring = true, summer = true, autumn = true, winter = true }

local dressed = nil

-- The island's season, spring when the game has none.
function slabs.season()
  local season = ui.setting("season")
  return Seasons[season] and season or "spring"
end

local function dress(document)
  local season = slabs.season()
  if dressed == season then
    return
  end
  dressed = season
  document:get("ground"):set_attribute("src", string.format(Pictures, season))
  local past = string.format(Pictures, season .. "_past")
  for day = 1, Days do
    document:get("slab-" .. day):set_attribute("src", past)
    writing.picture(document, "slab-" .. day, day - 1, PastSheet)
  end
  document:get("today-slab"):set_attribute("src", string.format(Pictures, season .. "_today"))
end

local function place(document, id, day)
  local element = document:get(id)
  for column = 0, Columns - 1 do
    element:set_class("column-" .. column, column == (day - 1) % Columns)
    element:set_class("row-" .. column, column == (day - 1) // Columns)
  end
end

local function draw_emblem(document, day, slot, cup, pair)
  local id = day .. "-" .. slot
  local emblem = document:get("emblem-" .. id)
  emblem:set_class("hidden", cup == nil)
  if cup == nil then
    return
  end
  emblem:set_class("pair", pair)
  emblem:set_class("first", slot == 0)
  emblem:set_class("second", slot == 1)
  writing.picture(document, "picture-" .. id, cup.emblem, Sheet)
  writing.show(document, "lock-" .. id, cup.shut)
  writing.show(document, "riddle-" .. id, not cup.known)
end

local function draw_day(document, day)
  local special, classes = {}, {}
  for _, cup in ipairs(cups.on(day)) do
    if cup.letter ~= nil then
      classes[cup.letter] = cup
    else
      special[#special + 1] = cup
    end
  end
  for slot = 0, Emblems - 1 do
    draw_emblem(document, day, slot, special[slot + 1], #special > 1)
  end
  for place_at, letter in ipairs(Letters) do
    local id = "letter-" .. day .. "-" .. (place_at - 1)
    slabs.grade(document:get(id), classes[letter])
    writing.show(document, id, classes[letter] ~= nil)
  end
end

-- A class's letter, in its colour when its cup is open to the player.
function slabs.grade(element, cup)
  for _, letter in ipairs(Letters) do
    element:set_class("grade-" .. letter, cup ~= nil and cup.letter == letter)
  end
  element:set_class("known", cup ~= nil and not cup.shut)
end

function slabs.choose(document, day)
  place(document, "chosen", day)
  place(document, "chosen-light-place", day)
  writing.show(document, "chosen-light-place", day ~= cups.today())
end

function slabs.draw(document)
  dress(document)
  local today = cups.today()
  place(document, "today-place", today)
  writing.picture(document, "today-slab", today - 1, TodaySheet)
  for day = 1, Days do
    writing.show(document, "slab-" .. day, day < today)
    document:get("day-" .. day):set_class("past", day < today)
    draw_day(document, day)
  end
end
