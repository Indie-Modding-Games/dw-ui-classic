-- The duel's lesson, from card_duel.lesson.*: one line at a time said by the teacher, over a table
-- that is dark but for the zone it speaks of. `do` is what the player has to do; "read" asks for
-- nothing. The game only takes that action while the lesson waits for it.

lesson_view = {}

local number = card_face.number
-- Each zone's left, top, width and height on the 1280x720 table, and where the box goes.
local Zones = {
  gems = { 526, 470, 192, 138, box = { 734, 474 } },
  hand = { 372, 566, 536, 200, box = { 400, 398 } },
  piles = { 12, 532, 224, 188, box = { 252, 532 } },
  numbers = { 164, 210, 438, 246, box = { 640, 268 } },
  points = { 250, 424, 146, 148, box = { 412, 430 } },
  creature = { 420, 196, 186, 264, box = { 640, 268 } },
  rival = { 674, 196, 186, 264, box = { 160, 268 } },
  attacks = { 160, 252, 262, 152, box = { 160, 420 } },
  clash = { 416, 196, 448, 264, box = { 400, 476 } },
}
-- The ones that are larger on a touch screen.
local TouchZones = {
  hand = { 344, 566, 592, 200, box = { 400, 356 } },
  piles = { 12, 532, 232, 188, box = { 262, 500 } },
  attacks = { 122, 232, 288, 210, box = { 122, 458 } },
}
local Middle = { 400, 290 }
-- The key and the words of what the player has to do.
local Asks = {
  read = { "confirm", "card_duel.prompt.next" },
  place = { "confirm", "card_duel.option.place" },
  charge = { "card_charge", "card_duel.option.charge" },
  evolve = { "confirm", "card_duel.option.evolve" },
  attack = { "battle_slot_1", "card_duel.option.attack" },
  support = { "confirm", "card_duel.option.support" },
}
local drawn = ""

local function put(document, id, left, top, width, height)
  local element = document:get(id)
  for name, value in pairs({ left = left, top = top, width = width, height = height }) do
    element:set_property(name, value .. "dp")
  end
end

-- Four dark sheets leave the zone in the open; without a zone the first one covers it all.
local function draw_dark(document, zone)
  local left, top, width, height = 0, 0, 0, 0
  if zone then
    left, top, width, height = table.unpack(zone)
  end
  put(document, "lesson-above", -640, -360, 2560, zone and top + 360 or 1440)
  put(document, "lesson-below", -640, top + height, 2560, zone and 1080 - top - height or 0)
  put(document, "lesson-left", -640, top, left + 640, height)
  put(document, "lesson-right", left + width, top, 1920 - left - width, height)
  document:get("lesson-ring"):set_class("none", zone == nil)
  put(document, "lesson-ring", left, top, width, height)
end

local function draw_box(document, line, asks, box)
  local place = document:get("lesson-box")
  place:set_property("left", box[1] .. "dp")
  place:set_property("top", box[2] .. "dp")
  document:get("lesson-text"):set_text(t("card_duel.lesson." .. line))
  document:get("lesson-step"):set_text(
    string.format("%d / %d", number("card_duel.lesson.step"), number("card_duel.lesson.steps"))
  )
  document:get("lesson-key"):set_prompt(asks[1])
  document:get("lesson-word"):set_text(t(asks[2]))
  document:get("lesson-menu-key"):set_prompt("cancel")
  local face = ui.setting("card_duel.lesson.portrait") or ""
  document
    :get("lesson-face")
    :set_property("decorator", face ~= "" and "image(" .. face .. "?downscale=smooth)" or "none")
end

function lesson_view.draw(document)
  local line = ui.setting("card_duel.lesson.line") or ""
  document:get("lesson"):set_class("none", line == "")
  document:get("scrim"):set_class("teaching", line ~= "")
  if line ~= "" then
    local name = ui.setting("card_duel.lesson.zone") or ""
    local zone = touch_input.active() and TouchZones[name] or Zones[name]
    local asks = Asks[ui.setting("card_duel.lesson.do") or "read"] or Asks.read
    document:get("lesson"):set_class("reading", asks == Asks.read)
    draw_dark(document, zone)
    draw_box(document, line, asks, zone and zone.box or Middle)
    if line ~= drawn and not timeline.off() then
      pose.enter(document, "lesson-box", 0.24, { y = 10, opacity = 0 })
    end
  end
  drawn = line
end
