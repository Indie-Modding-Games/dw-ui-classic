-- The course of the turn on the card duel's table: the stages with the big button, what the keys do
-- now, what the rival did and the band that opens a stage, from card_duel.stage, .step, .button,
-- .goal, .spot and card_duel.note.*.

turn_view = {}

local number = card_face.number
local Stages = { "prepare", "evolve", "battle" }
-- The letters of a stage's name that fit beside the others.
local StageLetters = 10
-- How long each page stays by itself, in seconds, once its movement is over and with no movement
-- at all.
local PageSeconds = {
  stage = { 0.75, 1.1 },
  rival_turn = { 0.75, 1.1 },
  rival_redrew = { 0.5, 1.3 },
  rival_placed = { 0.7, 1.4 },
  rival_charged = { 0.7, 1.3 },
  rival_evolved = { 0.8, 1.6 },
  rival_support = { 1.1, 1.8 },
  you_evolved = { 0.6, 1.4 },
  support_failed = { 1, 1.6 },
  strike = { 0.75, 1.6 },
  knockout = { 0.7, 1.8 },
  revived = { 0.8, 1.8 },
  over = { 0.9, 1.6 },
}
local FastReading = 0.6
-- The button's words by what it does; it skips the page when nothing is to be chosen.
local ButtonWords = {
  attack = "card_duel.option.attack",
  next = "card_duel.prompt.next",
  blocked = "card_duel.prompt.next",
  skip = "card_duel.option.skip",
}
local waited = 0
local leaving = false

local function show(document, id, shown)
  local element = document:get(id)
  element:set_class("hidden", not shown)
  return element
end

local function note_kind()
  return ui.setting("card_duel.note.kind") or ""
end

local function covered()
  return number("card_duel.details") == 1
    or number("card_duel.menu") >= 0
    or (ui.setting("card_duel.ask") or "") ~= ""
end

local function draw_band(document, kind)
  local shown = kind == "stage" or kind == "rival_turn"
  local band = show(document, "band", shown)
  if not shown then
    return
  end
  local stage = ui.setting("card_duel.stage") or ""
  local rival = kind == "rival_turn"
  band:set_class("rival", rival)
  document
    :get("band-title")
    :set_text(t(rival and "card_duel.turn_rival" or "card_duel.band." .. stage))
  local turn = number("card_duel.round")
  document:get("band-text"):set_text(
    (rival or stage == "prepare") and t("card_duel.round", { value = turn })
      or t("card_duel.band." .. stage .. "_text", {
        turn = turn,
        points = number("card_duel.side.0.points"),
      })
  )
end

-- What happened, on the side of whoever did it.
local function draw_notes(document, kind)
  local side = ui.setting("card_duel.note.side") or "you"
  local own = kind:sub(1, 6) == "rival_" or kind:sub(1, 4) == "you_"
  local spoken = kind ~= "" and kind ~= "stage" and kind ~= "rival_turn"
  local text = ""
  if spoken then
    text = t("card_duel.note." .. (own and kind or (kind .. "_" .. side)), {
      card = card_face.name(number("card_duel.note.card")),
      value = number("card_duel.note.value"),
    })
  end
  local battle = ui.setting("card_duel.stage") == "battle"
  for _, who in ipairs({ "you", "rival" }) do
    show(document, who .. "-note", spoken and side == who):set_text(text)
  end
  document:get("rival-note"):set_class("under-attacks", battle)
end

local function draw_hint_row(document, name, action, shown, key)
  show(document, "hint-" .. name, shown)
  if shown then
    document:get("hint-" .. name .. "-key"):set_prompt(action)
    if key ~= nil then
      document:get("hint-" .. name .. "-text"):set_text(t(key))
    end
  end
end

local function draw_hint(document, choosing)
  show(document, "hint", choosing)
  if not choosing then
    return
  end
  local step = ui.setting("card_duel.step") or ""
  local spot = ui.setting("card_duel.spot") or ""
  local slot = number("card_duel.spot.slot")
  local use = spot == "hand" and ui.setting("card_duel.hand." .. slot .. ".use") or ""
  document:get("hint"):set_class("over-attacks", ui.setting("card_duel.stage") == "battle")
  local prepares = step == "redraw" or step == "charge"
  document:get("hint-title"):set_text(t("card_duel.ask." .. (prepares and "prepare" or step)))
  draw_hint_row(
    document,
    "play",
    "confirm",
    use ~= "",
    use ~= "" and "card_duel.option." .. use or nil
  )
  draw_hint_row(document, "charge", "card_charge", number("card_duel.can_charge") == 1)
  draw_hint_row(document, "redraw", "card_redraw", number("card_duel.can_redraw") == 1)
  draw_hint_row(document, "deck", "confirm", spot == "deck")
  draw_hint_row(document, "look", "card_look", step ~= "attack")
  draw_hint_row(
    document,
    "menu",
    "cancel",
    true,
    step == "evolve_target" and "common.back" or "hud.menu"
  )
end

local function draw_stages(document)
  local current = ui.setting("card_duel.stage") or ""
  local scrim = document:get("scrim")
  local done = current ~= ""
  for _, name in ipairs(Stages) do
    local stage = document:get("stage-" .. name)
    done = done and name ~= current
    stage:set_class("current", name == current)
    stage:set_class("done", done)
    local word = t("card_duel.stage." .. name)
    local label = document:get("stage-" .. name .. "-name")
    label:set_text(word)
    label:set_class("long", (utf8.len(word) or 0) > StageLetters)
    scrim:set_class("stage-" .. name, name == current)
  end
end

local function draw_button(document, choosing, kind)
  local button = ui.setting("card_duel.button") or ""
  local spot = ui.setting("card_duel.spot") or ""
  local next_button = show(document, "next", choosing or kind ~= "")
  next_button:set_class("off", kind ~= "" or button == "blocked")
  next_button:set_class("focused", choosing and spot == "next")
  document:get("next-text"):set_text(t(ButtonWords[button] or "card_duel.button.skip"))
  local goal = ui.setting("card_duel.goal") or ""
  local key = "card_duel.goal."
    .. (choosing and (button == "blocked" and "blocked" or goal) or "page")
  local shown = show(document, "next-hint", kind ~= "" or (choosing and key ~= "card_duel.goal."))
  if shown then
    local confirms = kind ~= "" or spot == "next" or spot == "attack"
    show(document, "next-key", confirms):set_prompt("confirm")
    document:get("next-goal"):set_text(key ~= "card_duel.goal." and t(key) or "")
  end
end

function turn_view.draw(document)
  local kind = note_kind()
  local choosing = number("card_duel.choosing") == 1
  waited, leaving = 0, false
  draw_stages(document)
  draw_band(document, kind)
  draw_notes(document, kind)
  draw_hint(document, choosing)
  draw_button(document, choosing, kind)
  show(document, "veil", kind ~= "")
end

local function reading_time(kind)
  local seconds = PageSeconds[kind]
  if seconds == nil or timeline.off() then
    return seconds and seconds[2]
  end
  return seconds[1] * (ui.setting("card_motion") == "fast" and FastReading or 1)
end

-- Turns the page by itself once what moves on it is still and it has been read.
function turn_view.tick(document, seconds)
  local stays = reading_time(note_kind())
  if stays == nil or leaving or timeline.busy() then
    return
  elseif covered() or ui.setting("card_duel.view") ~= "duel" then
    return
  end
  waited = waited + seconds
  if waited >= stays then
    leaving = true
    table_motion.leave_page(document, function()
      ui.send(commands.CardDuelAction, "next")
    end)
  end
end
