-- What opens over the deck builder: the deck's menu, its name and the question before deleting it;
-- the last button's answer; and the keys at the foot.

windows = {}

local Rows, Hints = 7, 8
local RowHeight = 40
local HintsWidth, HintGap = 1214, 16
local Types = 5
local Middle = "50% 50%"

local MenuWords = { new = "new" }

-- The names on offer: the five colours of the cards and one more, for who has no keyboard.
function windows.ready_name(row)
  if row > Types then
    return board.say("name.favourite")
  end
  return t("card_duel.specialty." .. row - 1)
end

local function menu_row(row)
  if row >= board.number("menu.count") then
    return nil
  end
  local id = board.text("menu." .. row .. ".id")
  return board.say(MenuWords[id] or "menu." .. id), board.flag("menu." .. row .. ".enabled")
end

local Dialogs = {
  menu = {
    title = function()
      return board.deck_name(board.number("deck.cursor"))
    end,
    row = menu_row,
  },
  name = {
    title = function()
      return board.say("name.title")
    end,
    row = function(row)
      return row > 0 and windows.ready_name(row) or nil, true
    end,
  },
  delete = {
    title = function()
      local name = board.deck_name(board.number("deck.cursor"))
      return board.say("delete.question", { deck = name })
    end,
    row = function(row)
      return ({ board.say("delete.no"), board.say("menu.delete") })[row + 1], true
    end,
  },
}

-- The box of the name: what is typed, or in grey what the deck is called without one.
local function draw_name(document, chosen)
  local typed = board.text("name")
  document:get("name-box"):set_class("on", chosen)
  document:get("name-box"):set_class("bare", typed == "")
  document:get("name-caret"):set_text(chosen and "_" or "")
  local without = board.say("number", { number = board.number("deck.cursor") + 1 })
  board.write(document, "name-text", typed ~= "" and typed or without, 330)
end

function windows.draw(document)
  local kind = board.text("dialog")
  local dialog = Dialogs[kind]
  board.show(document, "dialog", dialog ~= nil)
  board.show(document, "veil", dialog ~= nil)
  if dialog == nil then
    return
  end
  local cursor = board.number("dialog.cursor")
  local named = kind == "name"
  board.write(document, "dialog-title", dialog.title(), 364)
  board.show(document, "name-box", named)
  if named then
    draw_name(document, cursor == 0)
  end
  local shown = 0
  for row = 0, Rows - 1 do
    local words, enabled = dialog.row(row)
    local element = board.show(document, "row-" .. row, words ~= nil)
    if words then
      local half = named and shown % 2 or 0
      local line = named and math.floor(shown / 2) + 1 or shown
      board.put(document, "row-" .. row, 18 + half * 186, 48 + line * RowHeight)
      element:set_class("half", named)
      element:set_class("on", row == cursor)
      element:set_class("off", not enabled)
      board.write(document, "row-" .. row .. "-text", words, named and 156 or 340)
      shown = shown + 1
    end
  end
  local lines = named and math.ceil(shown / 2) + 1 or shown
  local height = 48 + lines * RowHeight + 18
  local element = document:get("dialog")
  element:set_property("height", height .. "dp")
  element:set_property("top", (340 - height / 2) .. "dp")
end

function windows.draw_note(document)
  local note = board.text("note")
  board.show(document, "note", note ~= "")
  if note == "" then
    return
  end
  local key = note == "too_many_copies" and "fault." .. note or "note." .. note
  board.write(
    document,
    "note-text",
    board.say(key, {
      card = board.card_name(board.number("note.card")),
      count = board.number("note.count"),
    }),
    480,
    Middle
  )
end

-- The keys at the foot: the action whose key shows, its words and what a click on it asks for.
local function keys()
  local dialog = board.text("dialog")
  if dialog == "name" then
    local keep = { "confirm", board.say("hint.keep"), "confirm" }
    local back = { "cancel", board.say("hint.back"), "cancel" }
    if ui.device() == "gamepad" then
      return { keep, back }
    end
    -- Space writes a space here.
    keep.key = "enter"
    return { keep, { "erase", board.say("hint.erase"), "erase", key = "backspace" }, back }
  elseif dialog ~= "none" then
    return {
      { "confirm", t("card_duel.prompt.choose"), "confirm" },
      { "cancel", board.say("hint.back"), "cancel" },
    }
  end
  local area = board.text("area")
  local filters = area == "filters"
  return {
    { "confirm", filters and t("card_duel.prompt.choose") or board.say("hint.add"), "confirm" },
    { "deck_remove", board.say("hint.remove"), "remove" },
    { "deck_side", board.say(area == "cards" and "hint.to_deck" or "hint.to_cards"), "side" },
    { "deck_filters", board.say("hint.filters"), "filters" },
    { "deck_complete", board.say("hint.complete"), "complete" },
    { "deck_rename", board.say("menu.rename"), "rename" },
    { "deck_menu", board.say("hint.menu"), "menu" },
    { "cancel", board.say("hint.leave"), "cancel" },
  }
end

function windows.draw_hints(document)
  local list = keys()
  -- A pad has no button left for the name, which its menu also has.
  if ui.device() == "gamepad" and #list == Hints then
    table.remove(list, 6)
  end
  local ids, words, caps = {}, {}, {}
  for slot = 0, Hints - 1 do
    local hint = list[slot + 1]
    board.show(document, "hint-" .. slot, hint ~= nil)
    if hint then
      local key = document:get("hint-" .. slot .. "-key")
      if hint.key then
        key:set_text(t("prompt.key." .. hint.key))
      else
        key_cap.draw(document, "hint-" .. slot .. "-key", hint[1])
      end
      caps[slot + 1] = key
      ids[slot + 1], words[slot + 1] = "hint-" .. slot .. "-text", hint[2]
    end
  end
  board.write_row(document, ids, words, function()
    local room = HintsWidth
    for _, cap in ipairs(caps) do
      local _, _, width = cap:rect()
      room = room - width - HintGap
    end
    return room
  end)
end

function windows.hint_action(slot)
  local list = keys()
  if ui.device() == "gamepad" and #list == Hints then
    table.remove(list, 6)
  end
  return list[slot + 1] and list[slot + 1][3]
end
