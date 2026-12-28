-- What covers the card duel's table: the deck's thirty cards, a closer look at a card, the yes or
-- no question, the duel's menu and its end.

panels = {}

local number = card_face.number
local DeckCards, DeckColumns = 30, 10
local DeckGrid = { left = 60, top = 76, width = 117.5, height = 170, card = 104 }
local last_look = -1
local MenuEntries = 4
local Questions = {
  leave = {
    text = "card_duel.leave.question",
    yes = "card_duel.leave.yes",
    no = "card_duel.leave.no",
  },
  ["end"] = {
    text = "card_duel.question.end",
    yes = "card_duel.question.end_yes",
    no = "card_duel.leave.no",
  },
  redraw = {
    text = "card_duel.ask.redraw",
    yes = "card_duel.option.redraw",
    no = "card_duel.option.keep",
  },
}

local function show(document, id, shown)
  local element = document:get(id)
  element:set_class("hidden", not shown)
  return element
end

local function draw_deck(document)
  local cursor = number("card_duel.cursor")
  local count = 0
  for index = 0, DeckCards - 1 do
    local card, id = card_face.draw(document, "deck-" .. index, "card_duel.deck." .. index)
    card:set_property("left", (DeckGrid.left + index % DeckColumns * DeckGrid.width) .. "dp")
    card:set_property("top", (DeckGrid.top + index // DeckColumns * DeckGrid.height) .. "dp")
    card:set_class("focused", index == cursor)
    count = count + (id >= 0 and 1 or 0)
  end
  document:get("deck-count"):set_text(t("card_duel.deck.count", { value = count }))
end

local function deck_place(index)
  return {
    x = DeckGrid.left + index % DeckColumns * DeckGrid.width + DeckGrid.card / 2,
    y = DeckGrid.top + index // DeckColumns * DeckGrid.height + DeckGrid.card * 0.68,
    width = DeckGrid.card,
    angle = 0,
  }
end

-- The closer look opens from the card and closes back into it.
local function move_look(document, id, deck)
  local index = number("card_duel.detail.index")
  local step = index == (last_look + 1) % math.max(1, number("card_duel.detail.count")) and 1 or -1
  local from = id and index or last_look
  covers.look(document, id, step, function(card)
    return deck and deck_place(from) or covers.on_table(table_motion.now(), card)
  end)
  last_look = index
end

local function draw_facts(document, detail, creature)
  local values = {
    hp = tostring(number(detail .. ".hp")),
    cost = t("card_duel.points", { value = number(detail .. ".cost") }),
    worth = t("card_duel.points", { value = number(detail .. ".points") }),
  }
  for name, value in pairs(values) do
    show(document, "fact-" .. name, creature)
    document:get("fact-" .. name .. "-value"):set_text(value)
  end
end

local function draw_info_attacks(document, detail, id, creature)
  show(document, "info-attacks", creature)
  document:get("info-panel"):set_class("no-attacks", not creature)
  if not creature then
    return
  end
  for slot = 0, 2 do
    local row = "info-attack-" .. slot
    local cross = slot == 2 and number(detail .. ".cross") or 0
    card_face.fit(
      document:get(row .. "-name"),
      card_face.attack_name(id, slot),
      cross > 0 and 14 or 40,
      cross > 0 and 17 or 40
    )
    document:get(row .. "-value"):set_text(tostring(number(detail .. ".attack." .. slot)))
    document:get(row .. "-cross"):set_text(card_face.cross(cross))
  end
end

local function draw_info(document, deck)
  local detail = "card_duel.detail"
  local id = card_face.id(detail)
  local open = number("card_duel.details") == 1 and id >= 0
  move_look(document, open and id or nil, deck)
  if not open then
    return false
  end
  local kind = ui.setting(detail .. ".kind") or ""
  local creature = kind == "creature"
  card_face.draw(document, "info-card", detail)
  card_face.fit(document:get("info-name"), card_face.name(id), 16, 21)
  local described = document:get("info-kind")
  card_face.mark_specialty(described, creature and number(detail .. ".specialty") or -1)
  described:set_text(
    creature
        and t("card_duel.specialty." .. number(detail .. ".specialty")) .. " · " .. t(
          "card_duel.level." .. number(detail .. ".level")
        )
      or t("card_duel.kind." .. kind)
  )
  draw_facts(document, detail, creature)
  draw_info_attacks(document, detail, id, creature)
  local text = card_face.text(id)
  if text == "" and kind == "evolve" then
    text = t("card_duel.effect." .. number(detail .. ".effect"))
  end
  show(document, "info-support", creature and text ~= "")
  document:get("info-text"):set_text(text)
  local count = number("card_duel.detail.count")
  show(document, "info-turn", count > 1)
  document:get("info-left-key"):set_prompt("nav_left")
  document:get("info-right-key"):set_prompt("nav_right")
  key_pair.show_once(document, "info-right-key", "nav_left", "nav_right")
  document:get("info-count"):set_text(number("card_duel.detail.index") + 1 .. "/" .. count)
  document:get("info-close-key"):set_prompt("card_menu")
  return true
end

local function draw_question(document)
  local question = ui.setting("card_duel.ask") or ""
  covers.set(document, "ask", question ~= "")
  if question == "" then
    return false
  end
  local yes = number("card_duel.ask.yes") == 1
  local words = Questions[question]
  document:get("ask-text"):set_text(t(words.text))
  document:get("ask-yes"):set_text(t(words.yes))
  document:get("ask-no"):set_text(t(words.no))
  document:get("ask-yes"):set_class("focused", yes)
  document:get("ask-no"):set_class("focused", not yes)
  return true
end

local function draw_menu(document)
  local cursor = number("card_duel.menu")
  covers.set(document, "menu", cursor >= 0)
  for entry = 0, MenuEntries - 1 do
    document:get("menu-" .. entry):set_class("focused", entry == cursor)
  end
  local teaching = number("card_duel.lesson.steps") > 0
  document:get("menu-2"):set_text(t(teaching and "card_duel.lesson.skip" or "card_duel.leave.yes"))
  return cursor >= 0
end

local function draw_end(document)
  local result = ui.setting("card_duel.result") or "playing"
  local said = (ui.setting("card_duel.lesson.line") or "") ~= ""
  local ended = result ~= "playing" and number("card_duel.notes") == 0 and not said
  covers.set(document, "end", ended)
  if ended then
    document:get("end-title"):set_text(t("card_duel.result." .. result))
  end
  return ended
end

function panels.draw(document, view)
  local deck = view == "deck"
  local info = draw_info(document, deck)
  local asked = not deck and draw_question(document)
  local menu = not deck and draw_menu(document)
  local ended = not deck and draw_end(document)
  local guide = guide_view.draw(document)
  show(document, "deck-view", deck)
  covers.set(document, "shade", deck or info or asked or menu or ended or guide)
  document:get("scrim"):set_class("view-deck", deck)
  document:get("scrim"):set_class("view-guide", view == "guide")
  if view == "guide" then
    table_view.draw_cloth(document)
  elseif deck then
    table_view.draw_cloth(document)
    draw_deck(document)
    covers.lay(document, DeckCards)
    for _, name in ipairs({ "ask", "menu", "end" }) do
      covers.set(document, name, false)
    end
  end
end
