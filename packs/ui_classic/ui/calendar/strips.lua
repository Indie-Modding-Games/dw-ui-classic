-- The plates at the page's foot: today's and tomorrow's cups, the partner's entry and the keys.

strips = {}

local Slots = 8
local SlotWidth = 36
local Widths = { today = 382, tomorrow = 334, signed = 456 }
local Margins = 48
local HintRoom = 520
local SignedShare = 0.35
-- How much bigger the texts here are for a finger (structure.rcss).
local TouchSize = 1.12
-- The keys a hint tells, and the actions they send.
local Keys = {
  up = "move_up",
  left = "move_left",
  down = "move_down",
  right = "move_right",
  previous = "tab_previous",
  next = "tab_next",
  back = "cancel",
}

local function room_of(name, taken)
  local size = touch_input.active() and TouchSize or 1
  return Widths[name] - (Margins + taken) * size
end

local function draw_day(document, name, day)
  local held = cups.on(day)
  for slot = 0, Slots - 1 do
    local cup = held[slot + 1]
    writing.show(document, name .. "-" .. slot, cup ~= nil)
    if cup ~= nil then
      card.sign(document, name .. "-", slot, cup)
    end
  end
  local room = room_of(name, SlotWidth * math.min(#held, Slots))
  writing.put(document, name .. "-name", t("collections." .. name), room)
end

local function draw_entry(document)
  local room = room_of("signed", 0)
  writing.put(document, "signed-name", t("calendar.signed"), room * SignedShare)
  local cup, day = cups.entry()
  local text = t("calendar.nobody")
  if cup ~= nil then
    text = cup.name .. " · " .. cups.when(cups.ahead(day))
  end
  writing.put(document, "signed-cup", text, room * (1 - SignedShare))
end

function strips.keys(document)
  writing.whole("hints", "hint-first", "hint-last", HintRoom)
  for name, action in pairs(Keys) do
    pad_key.set(document, "key-" .. name, action)
  end
  for _, name in ipairs({ "left", "down", "right" }) do
    key_pair.show_once(document, "key-" .. name, "move_up", Keys[name])
  end
end

function strips.draw(document)
  draw_day(document, "today", cups.today())
  draw_day(document, "tomorrow", cups.day_after(cups.today(), 1))
  draw_entry(document)
end
