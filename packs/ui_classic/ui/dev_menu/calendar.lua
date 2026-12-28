-- The day and the hour: the year's days with their cups, the steps and the hours. A jump leaves the
-- partner as it is unless "it ages too" is on. In co-op the day belongs to everybody
-- (dev_menu.can_jump false).

dev_calendar = {}

local Days = 30
local Speeds = { 1, 2, 4, 8, 16 }
local Hours = { dawn = 6, morning = 9, noon = 12, dusk = 18, night = 21 }
local Steps = { ["day-back"] = -1, ["day-next"] = 1, ["day-five"] = 5 }

local ages = false
local looked = 0

local time_ids = {
  "time-day-back",
  "time-day-next",
  "time-day-five",
  "time-cup",
  "time-dawn",
  "time-morning",
  "time-noon",
  "time-dusk",
  "time-night",
  "time-hour-next",
  "time-speed-1",
  "time-speed-2",
  "time-speed-4",
  "time-speed-8",
  "time-speed-16",
  "time-ages",
}

function dev_calendar.ids()
  local ids = { "year" }
  for day = 1, dev_facts.number("days_per_year") do
    ids[#ids + 1] = "day-" .. day
  end
  for _, id in ipairs(time_ids) do
    ids[#ids + 1] = id
  end
  return ids
end

function dev_calendar.first()
  return "day-" .. math.max(1, math.min(Days, dev_facts.number("day")))
end

function dev_calendar.date_text()
  return t("dev_menu.date", { day = dev_facts.number("day"), year = dev_facts.number("year") })
end

-- The game's date and hour, or nil when they did not move.
local function moved_from(minute)
  return function()
    if dev_calendar.minute() == minute then
      return nil
    end
    return dev_calendar.date_text() .. ", " .. dev_facts.time()
  end
end

function dev_calendar.minute()
  local days = (dev_facts.number("year") - 1) * dev_facts.number("days_per_year")
    + dev_facts.number("day")
    - 1
  return (days * 24 + dev_facts.number("hour")) * 60 + dev_facts.number("minute")
end

local function goes_back(what)
  local kind, first, second = string.match(what, "^(%a+) (-?%d+) ?(%d*)$")
  local value = tonumber(first)
  if kind == "to" then
    local year, day = dev_facts.number("year"), dev_facts.number("day")
    return value < year or (value == year and tonumber(second) < day)
  end
  if kind == "hour" then
    return value * 60 < dev_facts.number("hour") * 60 + dev_facts.number("minute")
  end
  return value < 0
end

-- `name` is what the quick page repeats; without one (a date is there already) it keeps the last
-- thing it had.
local jump
function jump(what, name)
  if not dev_facts.on("can_jump") then
    dev_facts.refuse(t("dev_menu.no_jump"))
    return
  end
  if ages and goes_back(what) then
    dev_facts.refuse(t("dev_menu.no_back"))
    return
  end
  looked = 0
  local line = string.format('date("%s%s")', what, ages and " ages" or "")
  local again = name ~= nil
      and {
        name = name,
        go = function()
          jump(what, name)
        end,
      }
    or dev_facts.last
  dev_facts.run({ line }, moved_from(dev_calendar.minute()), again)
end

local function days_text(days)
  if days == 1 or days == -1 then
    return t(days == 1 and "dev_menu.day_after" or "dev_menu.day_before")
  end
  return t("dev_menu.days_on", { days = days })
end

local function to_day(year, day)
  jump(string.format("to %d %d", year, day))
end

local function to_cup()
  local day = dev_facts.number("next_cup")
  if day < 1 then
    dev_facts.refuse(t("dev_menu.no_cup"))
    return
  end
  local year = dev_facts.number("year") + (day <= dev_facts.number("day") and 1 or 0)
  to_day(year, day)
end

function dev_calendar.press(_document, id)
  local speed = string.match(id, "^speed%-(%d+)$")
  if speed ~= nil then
    dev_facts.run({ string.format('clock_speed("%s")', speed) }, function()
      return t("dev_menu.clock_speed", { speed = dev_facts.number("clock_speed") })
    end)
  elseif Steps[id] ~= nil then
    jump("days " .. Steps[id], days_text(Steps[id]))
  elseif Hours[id] ~= nil then
    jump("hour " .. Hours[id])
  elseif id == "hour-next" then
    jump("hours 1", t("dev_menu.hours_on", { hours = 1 }))
  elseif id == "cup" then
    to_cup()
  elseif id == "ages" then
    ages = not ages
  end
  refresh_menu()
end

function dev_calendar.go(_document, day)
  to_day(dev_facts.number("year"), day)
  refresh_menu()
end

function dev_calendar.step_year(_document, step)
  local year = dev_facts.number("year") + step
  if year >= 1 then
    to_day(year, dev_facts.number("day"))
  end
  refresh_menu()
end

local function about_day(day)
  if not dev_facts.on("can_jump") then
    return t("dev_menu.no_jump")
  end
  local cup = dev_facts.text("days." .. day .. ".cup")
  local about = t("dev_menu.day_number", { day = day })
  if cup == "" then
    return t("dev_menu.day_plain", { day = about })
  end
  return t("dev_menu.day_cup", { day = about, cup = t(cup) })
end

-- The day the cursor is on; the game's own after a jump.
local function write_about(document)
  local day = looked > 0 and looked or dev_facts.number("day")
  dev_facts.write(document, "day-about-text", about_day(day))
end

function dev_calendar.look(document, day)
  looked = day
  write_about(document)
end

-- The buttons both pages have: the days' steps, the next cup and the speed in use.
function dev_calendar.write_steps(document, prefix)
  local write = dev_facts.write
  local can = dev_facts.on("can_jump")
  for id, days in pairs(Steps) do
    write(document, prefix .. id .. "-text", days_text(days))
    document:get(prefix .. id):set_class("off", not can)
  end
  write(document, prefix .. "hour-next-text", t("dev_menu.hours_on", { hours = 1 }))
  local day = dev_facts.number("next_cup")
  local text = day > 0 and t("dev_menu.next_cup", { day = day }) or t("dev_menu.no_cup")
  write(document, prefix .. "cup-text", text)
  document:get(prefix .. "cup"):set_class("off", day == 0 or not can)
  for _, speed in ipairs(Speeds) do
    document
      :get(prefix .. "speed-" .. speed)
      :set_class("on", dev_facts.number("clock_speed") == speed)
  end
end

function dev_calendar.refresh(document)
  dev_calendar.write_steps(document, "time-")
  local today = dev_facts.number("day")
  local any_closed = false
  dev_facts.write(document, "year-value", tostring(dev_facts.number("year")))
  dev_facts.write(document, "time-day-value", dev_calendar.date_text())
  dev_facts.write(document, "time-hour-value", dev_facts.time())
  for day = 1, Days do
    local cell = document:get("day-" .. day)
    cell:set_class("hidden", day > dev_facts.number("days_per_year"))
    cell:set_class("today", day == today)
    local cup = dev_facts.text("days." .. day .. ".cup") ~= ""
    local closed = cup and not dev_facts.on("days." .. day .. ".open")
    cell:set_class("cup", cup)
    cell:set_class("closed", closed)
    any_closed = any_closed or closed
  end
  document:get("crown-line"):set_class("hidden", not any_closed)
  write_about(document)
  document:get("time-ages"):set_class("on", ages)
  dev_facts.write(document, "time-ages-value", t(ages and "dev_menu.on" or "dev_menu.off"))
end

-- Left and right change the year; the days wrap to the next row.
function dev_calendar.action(document, id, action)
  if id == "year" and (action == "left" or action == "right") then
    dev_calendar.step_year(document, action == "left" and -1 or 1)
    return true
  end
  return false
end
