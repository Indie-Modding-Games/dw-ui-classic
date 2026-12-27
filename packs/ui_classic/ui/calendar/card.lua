-- The plate at the side: the chosen day, its cups and what is known of the chosen one.

card = {}

local Rows = 6
local Facts = 4
local Signs = { columns = 10, width = 54, height = 54 }
local Large = { columns = 6, width = 291, height = 255 }
local States = {
  open = "calendar.open",
  closed = "calendar.closed",
  unknown = "calendar.closed",
  won = "calendar.won",
}
local NameRoom, StateRoom = 300, 160
local LabelRoom, ValueRoom = 220, 280
local AboutRoom, FactRoom = 504, 272
-- A list of days longer than this many letters takes several lines.
local LineOfDays = 18

-- How much bigger this plate is for a finger (structure.rcss).
local TouchSize = 1.17

local show = writing.show

local function put(document, id, text, room)
  local size = touch_input.active() and TouchSize or 1
  writing.put(document, id, text, room and room * size)
end

local function mark(element, class)
  for _, name in ipairs({ "good", "bad", "told", "quiet" }) do
    element:set_class(name, name == class)
  end
end

-- A cup's small sign: its class's letter or its emblem.
function card.sign(document, prefix, slot, cup)
  show(document, prefix .. "sign-" .. slot, cup.letter == nil)
  local grade = document:get(prefix .. "grade-" .. slot)
  grade:set_class("hidden", cup.letter == nil)
  if cup.letter == nil then
    writing.picture(document, prefix .. "sign-" .. slot, cup.emblem, Signs)
  else
    grade:set_text(cup.letter)
    slabs.grade(grade, cup)
  end
end

local function draw_row(document, slot, cup, chosen)
  document:get("cup-" .. slot):set_class("on", chosen)
  card.sign(document, "cup-", slot, cup)
  put(document, "cup-name-" .. slot, cup.name, NameRoom)
  put(document, "cup-state-" .. slot, t(States[cup.state]), StateRoom)
  mark(document:get("cup-name-" .. slot), cup.known and not cup.shut and "" or "quiet")
  local state = document:get("cup-state-" .. slot)
  mark(state, cup.state == "won" and "good" or cup.state == "open" and "told" or "quiet")
end

local function fact(list, label, value, class)
  list[#list + 1] = { label = label, value = value, class = class or "" }
end

local function counted(list, label, done, total)
  local value = string.format("%d / %d", math.min(done, total), total)
  fact(list, label, value, done >= total and "good" or "")
end

local function result(list, label, won)
  fact(list, label, t(won and "calendar.won" or "collections.not_won"), won and "good" or "")
end

local function opening(list, about)
  if about.class_a_needed then
    result(list, about.class_a, about.class_a_won)
  else
    fact(list, t("calendar.opens"), t("calendar.opens_how"))
  end
  if about.rivals_needed > 0 then
    counted(list, t("calendar.rivals"), about.rivals, about.rivals_needed)
  end
  if about.recruits_needed > 0 then
    counted(list, t("calendar.recruits"), about.recruits, about.recruits_needed)
  end
end

local function facts_of(day, cup)
  local list = {}
  if not cup.known then
    fact(list, t("calendar.opens"), t("calendar.opens_how"))
    return list
  end
  local about = cups.details(cup.row)
  if cup.shut then
    opening(list, about)
  else
    fact(list, t("calendar.entries"), cups.entries_time(day))
    fact(list, t("calendar.enter"), cups.enter_time())
  end
  local admits = about.admits
  fact(
    list,
    cups.partner(),
    t(admits and "calendar.can" or "calendar.cannot"),
    admits and "good" or "bad"
  )
  if not cup.shut then
    result(list, t("calendar.result"), cup.state == "won")
  end
  return list
end

local function draw_facts(document, list)
  for slot = 0, Facts - 1 do
    local entry = list[slot + 1]
    show(document, "row-" .. slot, entry ~= nil)
    if entry ~= nil then
      put(document, "row-label-" .. slot, entry.label, LabelRoom)
      put(document, "row-value-" .. slot, entry.value, ValueRoom)
      mark(document:get("row-value-" .. slot), entry.class)
    end
  end
end

-- Days in a row are joined: "1–5, 7–11".
local function written_days(days)
  local parts, from = {}, 1
  for at, day in ipairs(days) do
    if days[at + 1] ~= day + 1 then
      parts[#parts + 1] = from == at and tostring(day) or days[from] .. "–" .. day
      from = at + 1
    end
  end
  return table.concat(parts, ", ")
end

local function draw_days(document, days)
  local text = written_days(days)
  local long = utf8.len(text) > LineOfDays
  document:get("about"):set_class("many-days", long)
  put(document, "held", text, not long and FactRoom or nil)
end

local function draw_about(document, day, cup)
  put(document, "about-name", cup.name, AboutRoom)
  local banner = cup.banner ~= ""
  show(document, "about-picture", not banner)
  show(document, "about-banner", banner)
  show(document, "about-lock", cup.shut)
  if banner then
    document
      :get("about-banner")
      :set_property("decorator", "image(" .. cup.banner .. " contain center center)")
  else
    writing.picture(document, "about-picture", cup.emblem, Large)
  end
  local days, nearest = cups.days_of(cup.row), nil
  for _, held in ipairs(days) do
    nearest = math.min(nearest or cups.ahead(held), cups.ahead(held))
  end
  draw_days(document, days)
  put(document, "next", cups.when(nearest or 0), FactRoom)
  draw_facts(document, facts_of(day, cup))
end

-- The first cup of the list shown, so that the chosen one is among them.
local function first_shown(count, chosen)
  return math.max(0, math.min(chosen - Rows, count - Rows))
end

-- `chosen` counts the day's cups from 1.
function card.draw(document, day, chosen)
  local held = cups.on(day)
  put(document, "card-day", t("calendar.day", { day = day }), 230)
  local passed = day < cups.today()
  put(document, "card-when", passed and "" or cups.when(cups.ahead(day)), 250)
  local first = first_shown(#held, chosen)
  for slot = 0, Rows - 1 do
    local cup = held[first + slot + 1]
    show(document, "cup-" .. slot, cup ~= nil)
    if cup ~= nil then
      draw_row(document, slot, cup, first + slot + 1 == chosen)
    end
  end
  show(document, "more", #held > Rows)
  put(document, "more", chosen .. " / " .. #held)
  show(document, "about", #held > 0)
  show(document, "none", #held == 0)
  if #held > 0 then
    draw_about(document, day, held[chosen])
  else
    local arena = cups.arena_open()
    document:get("none-note"):set_text(t(arena and "calendar.none_note" or "calendar.no_arena"))
  end
  return first
end
