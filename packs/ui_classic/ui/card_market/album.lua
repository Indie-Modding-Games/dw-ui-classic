-- The spare copies to hand in, the collection with its prizes, a card up close and the whole
-- collection of the pack shop.

album = {}

album.Backs = { "book", "snowflake", "flame", "leaf", "moon", "gear", "sun", "infinity" }

local SpareColumns = 6
local AlbumColumns = 13
local Sets = 6
local Steps = 4
local StepsLeft, StepsWidth, StepWidth = 30.7, 1060, 440
local OwnedWidth = 80
local Attacks = 3

local function dp(value)
  return string.format("%.1fdp", value)
end

local function draw_marked(document)
  local marked = widgets.number("sell.marked")
  widgets.write(document, "marked-title", "sell.marked", { count = marked })
  for rarity = 0, widgets.Rarities - 1 do
    local count = widgets.number("sell.rarity." .. rarity .. ".count")
    widgets.show(document, "sell-row-" .. rarity, count > 0)
    widgets.write(document, "sell-row-" .. rarity .. "-name", "result.group", {
      rarity = t("card_market.rarity." .. rarity),
      count = count,
    })
    document
      :get("sell-row-" .. rarity .. "-bits")
      :set_text(widgets.thousands(widgets.number("sell.rarity." .. rarity .. ".bits")))
  end
  for _, name in ipairs({ "bits", "points" }) do
    local value = widgets.thousands(widgets.number("sell." .. name))
    document:get("sum-" .. name .. "-text"):set_text(value)
    document:get("trade-" .. name .. "-text"):set_text(value)
    local button = document:get("trade-" .. name)
    button:set_class("on", widgets.text("sell.focus") == name)
    button:set_class("off", marked == 0)
  end
end

function album.draw_spares(document)
  local choosing = widgets.text("sell.focus") == "cards"
  local count = cards.count()
  for slot = 0, count - 1 do
    local column, line = slot % SpareColumns, math.floor(slot / SpareColumns)
    local left, top = 39.3 + column * 132, 136 + line * 257.3
    local marked = cards.flag(slot, "marked")
    cards.place(document, slot, left, top, 121.3, {
      focused = choosing and slot == cards.cursor(),
      behind = not marked,
    })
    local label, id = cards.label(
      document,
      left + 2,
      top + 174.7,
      117.3,
      "sell",
      t("card_market.sell.count", { count = cards.figure(slot, "count") })
    )
    label:set_class("on", marked)
    document:get(id .. "-bits"):set_text(widgets.thousands(cards.figure(slot, "worth")))
  end
  widgets.header(document, t("card_market.sell.title"), widgets.place())
  local keep = { count = widgets.number("keep") }
  widgets.write(document, "spares-note", "sell.note", keep)
  widgets.write(document, "spares-none", count == 0 and "sell.none", keep)
  draw_marked(document)
  widgets.hints(document, {
    { "nav_left", "choose", nil, "nav_right" },
    { "confirm", choosing and "mark" or "trade" },
    { "menu", "mark_all" },
    { "card_look", "to_trade" },
    { "cancel", "leave" },
  })
end

local function draw_sets(document, chosen)
  for set = 0, Sets - 1 do
    local prefix = "album.set." .. set .. "."
    local id = widgets.text(prefix .. "id")
    local owned, total = widgets.number(prefix .. "owned"), widgets.number(prefix .. "total")
    local row = document:get("set-" .. set)
    row:set_class("on", set == chosen)
    row:set_class("whole", owned >= total)
    widgets.sign(document, "set-" .. set .. "-sign", id)
    document:get("set-" .. set .. "-name"):set_text(widgets.pack_name(id))
    widgets.choose_class(document:get("set-" .. set .. "-bar"), "set-", widgets.Sets, id)
    widgets.fill(document, "set-" .. set .. "-bar", 0, total > 0 and owned / total * 100 or 0)
    widgets.write(document, "set-" .. set .. "-count", "owned", { owned = owned, total = total })
    widgets.choose_class(
      document:get("set-" .. set .. "-back"),
      "back-",
      album.Backs,
      widgets.text(prefix .. "back")
    )
  end
end

-- The last step gives the legend's back, table and title: the bar has room for the name only.
local function step_prize(step, prize)
  return t(step == Steps - 1 and "card_market.complete.table_name" or "card_market.prize." .. prize)
end

local function draw_goal(document)
  local owned, total = widgets.number("album.owned"), widgets.number("album.total")
  widgets.write(document, "goal-steps", "album.steps", {
    done = widgets.number("album.steps_done"),
    total = widgets.number("album.steps"),
  })
  local share = total > 0 and owned / total or 0
  widgets.fill(document, "goal-bar", 0, share * 100)
  document:get("goal-owned"):set_text(tostring(owned))
  document
    :get("goal-owned")
    :set_property("left", dp(StepsLeft + share * StepsWidth - OwnedWidth / 2))
  local count = widgets.number("album.step.count")
  for step = 0, Steps - 1 do
    local element = widgets.show(document, "step-" .. step, step < count)
    if step < count then
      local prefix = "album.step." .. step .. "."
      local wanted = widgets.number(prefix .. "cards")
      local centre = StepsLeft + wanted / math.max(1, total) * StepsWidth
      element:set_class("done", widgets.flag(prefix .. "done"))
      element:set_property(
        "left",
        dp(step == Steps - 1 and centre + 18 - StepWidth or centre - StepWidth / 2)
      )
      document
        :get("step-" .. step .. "-text")
        :set_text(wanted .. " · " .. step_prize(step, widgets.text(prefix .. "id")))
    end
  end
  widgets.trophy(document, "goal-trophy")
  document:get("goal"):set_class("whole", owned >= total)
end

function album.draw(document)
  local chosen = widgets.number("album.set")
  local prefix = "album.set." .. chosen .. "."
  local missing = widgets.flag("album.missing")
  widgets.header(
    document,
    t(widgets.flag("exchange") and "card_market.exchange.title" or "card_market.album.title"),
    t("card_market.have_cards", {
      owned = widgets.number("album.owned"),
      total = widgets.number("album.total"),
    })
  )
  draw_sets(document, chosen)
  widgets.write(document, "page-title", "set." .. widgets.text(prefix .. "id"))
  for rarity = 0, widgets.Rarities - 1 do
    widgets.write(document, "page-rarity-" .. rarity .. "-text", "owned", {
      owned = widgets.number("rarity." .. rarity .. ".owned"),
      total = widgets.number("rarity." .. rarity .. ".total"),
    })
  end
  local count = cards.count()
  widgets.write(
    document,
    "page-count",
    missing and "album.missing" or "album.cards",
    { count = count }
  )
  widgets.show(document, "page-none", count == 0)
  for slot = 0, count - 1 do
    local column, line = slot % AlbumColumns, math.floor(slot / AlbumColumns)
    cards.place(document, slot, 360 + column * 68.3, 134.7 + line * 92, 63.3, {
      lacking = cards.figure(slot, "copies") == 0,
      focused = slot == cards.cursor(),
      layer = slot == cards.cursor() and 2 or 1,
    })
  end
  draw_goal(document)
  widgets.hints(document, {
    { "nav_up", "set", nil, "nav_down" },
    { "nav_left", "card", nil, "nav_right" },
    { "confirm", "look" },
    { "menu", missing and "all_cards" or "missing" },
    { "cancel", "leave" },
  })
end

local function draw_creature(document, prefix, id, creature)
  for slot = 0, Attacks - 1 do
    widgets.show(document, "attack-" .. slot, creature)
    if creature then
      document:get("attack-" .. slot .. "-name"):set_text(card_face.attack_name(id, slot))
      document
        :get("attack-" .. slot .. "-value")
        :set_text(tostring(card_face.number(prefix .. ".attack." .. slot)))
    end
  end
  document
    :get("facts-cross")
    :set_text(creature and card_face.cross(card_face.number(prefix .. ".cross")) or "")
end

-- The set the card comes from and its place there, the copies the player has, and the shiny one.
local function draw_owned(document, shiny)
  local set = widgets.text("look.set")
  widgets.show(document, "fact-set", set ~= "")
  if set ~= "" then
    widgets.sign(document, "fact-set-sign", set)
    document
      :get("fact-set-name")
      :set_text(widgets.pack_name(set) .. " · " .. t("card_market.set." .. set))
    widgets.write(document, "fact-set-place", "owned", {
      owned = widgets.number("look.place"),
      total = widgets.number("look.total"),
    })
  end
  local rarity, copies = cards.figure(0, "rarity"), cards.figure(0, "copies")
  widgets.rarity_icon(document, "fact-copies-rarity", rarity)
  widgets.write(document, "fact-copies-name", "rarity." .. rarity)
  widgets.write(document, "fact-copies-count", copies > 0 and "have" or "have_none", {
    count = copies,
  })
  widgets.show(document, "fact-shiny", set ~= "")
  local owned = document:get("fact-shiny-owned")
  owned:set_class("gold", shiny)
  owned:set_class("mut", not shiny)
  local one_in = widgets.number("shiny_one_in")
  if shiny or one_in == 0 then
    owned:set_text(t(shiny and "common.yes" or "common.no"))
  else
    owned:set_text(t("card_market.has.shiny", { count = one_in }))
  end
end

-- What the card up close costs in points, with the button that asks for it.
local function draw_exchange(document, hints)
  local points = widgets.number("look.points")
  if points > 0 then
    table.insert(hints, 2, { "confirm", "exchange", { points = widgets.thousands(points) } })
  end
  widgets.header(
    document,
    t("card_market.exchange.title"),
    points > 0
        and t("card_market.exchange.cost", {
          points = widgets.thousands(points),
          count = widgets.thousands(widgets.number("points")),
        })
      or t("card_market.exchange.fixed")
  )
end

function album.draw_card(document)
  local prefix = "card_market.card.0"
  local id = card_face.id(prefix)
  local kind = ui.setting(prefix .. ".kind") or ""
  local creature = kind == "creature"
  cards.place(document, 0, 220, 100, 340, { rim = cards.figure(0, "rarity") })
  document:get("facts-name"):set_text(cards.name(0))
  document:get("facts"):set_class("wordy", not creature)
  draw_creature(document, prefix, id, creature)
  if creature then
    document:get("facts-kind"):set_text(table.concat({
      t("card_duel.specialty." .. card_face.number(prefix .. ".specialty")),
      t("card_duel.level." .. card_face.number(prefix .. ".level")),
      card_face.number(prefix .. ".hp") .. " " .. t("card_duel.hp_word"),
    }, " · "))
  elseif kind ~= "classic" then
    document:get("facts-kind"):set_text(t("card_duel.kind." .. kind))
  else
    widgets.write(document, "facts-kind", "pack.classic")
  end
  local text = id >= 0 and card_face.text(id) or ""
  document:get("facts-text"):set_text(text)
  document:get("facts"):set_class("brief", text == "")
  local shiny = cards.flag(0, "shiny")
  draw_owned(document, shiny)
  local choices = widgets.number("album.choices")
  local hints = { { "nav_left", "card", nil, "nav_right" }, { "cancel", "back" } }
  if choices > 0 and not shiny and id >= 0 then
    table.insert(hints, 2, { "card_redraw", "shiny" })
  end
  if widgets.flag("exchange") then
    draw_exchange(document, hints)
  else
    widgets.header(
      document,
      t("card_market.album.title"),
      choices > 0 and t("card_market.album.choices", { count = choices }) or ""
    )
  end
  widgets.hints(document, hints)
end

function album.draw_complete(document)
  for set = 0, Sets - 1 do
    widgets.choose_class(
      document:get("whole-back-" .. set),
      "back-",
      album.Backs,
      widgets.text("album.set." .. set .. ".back")
    )
  end
  widgets.trophy(document, "whole-trophy")
  widgets.trophy(document, "prize-trophy-art")
  widgets.write(document, "whole-text", "have_cards", {
    owned = widgets.number("album.owned"),
    total = widgets.number("album.total"),
  })
  widgets.hints(document, { { "confirm", "next" } })
end
