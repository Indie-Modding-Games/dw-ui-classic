-- The field clock's pictures: the dial's minute hand and hour dot, and the time's figures as
-- picture cells (#field-time-digit-<i> with the class d-<figure>) for a skin that draws them with
-- sprites.

hud_clock = {}

local minute_hand_degrees = 6
local hour_dot_degrees = 15
local hour_dot_radius_percent = 50
-- The ring of the round minimap is the day: from midnight at its lower left over noon at the top to
-- midnight at its lower right, with this many degrees open at each side of the bottom.
local orbit_gap_degrees = 48

function hud_clock.draw_dial(document, clock)
  document:get("field-clock"):set_class("night", clock.night)
  document
    :get("field-clock-minute-hand")
    :set_property("transform", string.format("rotate(%ddeg)", clock.minute * minute_hand_degrees))
  local angle = math.rad(clock.hour * hour_dot_degrees)
  local dot = document:get("field-clock-hour-dot")
  dot:set_property("left", string.format("%.2f%%", 50 + hour_dot_radius_percent * math.sin(angle)))
  dot:set_property("top", string.format("%.2f%%", 50 - hour_dot_radius_percent * math.cos(angle)))
end

function hud_clock.draw_orbit(document, clock)
  local hour = clock.hour + clock.minute / 60
  local angle = math.rad(orbit_gap_degrees - 180 + hour / 24 * (360 - 2 * orbit_gap_degrees))
  document:get("minimap"):set_class("night", clock.phase == "night")
  for _, id in ipairs({ "minimap-sun", "minimap-moon" }) do
    local body = document:get(id)
    body:set_property("left", string.format("%.2f%%", 50 + 50 * math.sin(angle)))
    body:set_property("top", string.format("%.2f%%", 50 - 50 * math.cos(angle)))
  end
end

function hud_clock.draw_digits(document, figures)
  for index = 1, #figures do
    local cell = document:get("field-time-digit-" .. (index - 1))
    local figure = figures:sub(index, index)
    for digit = 0, 9 do
      cell:set_class("d-" .. digit, tostring(digit) == figure)
    end
  end
end
