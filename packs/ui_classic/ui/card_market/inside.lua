-- A pack up close (what it has, the last packs and the player's luck with its set) and its odds in
-- full: the table of each card, the guarantees and when an SS comes.

inside = {}

local Slots = 3
local LastPacks = 10
local Pillars = 30
local PillarPitch, LowPillar, PillarRoom = 13, 6.7, 54.7
local Rows = 6
local Columns = 30
local ColumnLeft, ColumnPitch, CurveTop, CurveHeight = 81, 16.4, 90, 360
local CurveWidth = 597.3
local CurveLines = 5
local CurvePacks = { 1, 5, 10, 15, 20, 25, 30 }
local Dash = "–"

local function dp(value)
  return string.format("%.1fdp", value)
end

-- The pack's plain cards: neighbours with the same chances are one group { first, last, odds }.
local function groups()
  local list = {}
  local first = 1
  for slot = 0, widgets.number("slot.count") - 1 do
    local count = widgets.number("slot." .. slot .. ".count")
    local odds, same = {}, list[#list] ~= nil
    for rarity = 0, widgets.Rarities - 1 do
      odds[rarity] = widgets.number("slot." .. slot .. ".chance." .. rarity)
      same = same and odds[rarity] == list[#list].odds[rarity]
    end
    if same then
      list[#list].last = first + count - 1
    else
      list[#list + 1] = { first = first, last = first + count - 1, odds = odds }
    end
    first = first + count
  end
  return list
end

local function group_name(group)
  if group.first == group.last then
    return t("card_market.card_number", { number = group.first })
  end
  return t("card_market.card_range", { first = group.first, last = group.last })
end

local function is_sure(odds)
  for rarity = 0, widgets.Rarities - 1 do
    if odds[rarity] == 100 then
      return true
    end
  end
  return false
end

local function fill_odds(document, id, odds)
  for rarity = 0, widgets.Rarities - 1 do
    widgets.fill(document, id, rarity, odds[rarity])
  end
end

local function draw_contents(document)
  widgets.write(document, "has-title", "has.title")
  local list = groups()
  for slot = 0, Slots - 1 do
    local group = list[slot + 1]
    widgets.show(document, "slot-" .. slot, group ~= nil)
    if group then
      local id = "slot-" .. slot
      document:get(id .. "-name"):set_text(group_name(group))
      widgets.write(document, id .. "-note", is_sure(group.odds) and "has.always")
      fill_odds(document, id .. "-bar", group.odds)
      rack.draw_odds(document, id .. "-odd", group.odds)
    end
  end
  local odds, last = rack.last_odds()
  widgets.show(document, "has-last", last ~= nil)
  if last then
    widgets.write(document, "has-last-name", "has.last", { number = last })
    fill_odds(document, "last-bar", odds)
    rack.draw_odds(document, "last-odd", odds)
  end
  local shiny = widgets.number("shiny_one_in")
  widgets.write(document, "has-shiny", shiny > 0 and "has.shiny" or "has.new", { count = shiny })
end

local function draw_recent(document)
  local count, opened = widgets.number("luck.last.count"), widgets.number("luck.opened")
  widgets.show(document, "recent-none", count == 0)
  for slot = 0, LastPacks - 1 do
    widgets.show(document, "recent-" .. slot, slot < count)
    if slot < count then
      widgets.rarity_icon(
        document,
        "recent-" .. slot .. "-rarity",
        widgets.number("luck.last." .. slot)
      )
      document:get("recent-" .. slot .. "-number"):set_text(tostring(opened - count + slot + 1))
    end
  end
end

-- The chance of an SS in the pack that follows `without` packs with none, in percent.
local function ss_chance(without)
  local from, at = widgets.number("luck.ss_from"), widgets.number("luck.ss_at")
  local base = widgets.number("luck.ss_base")
  if at > 0 and without + 1 >= at then
    return 100
  end
  local steps = from > 0 and math.max(0, without + 2 - from) or 0
  return math.min(100, base + steps * widgets.number("luck.ss_step"))
end

local function draw_ss(document)
  local since, from, at =
    widgets.number("luck.since_ss"), widgets.number("luck.ss_from"), widgets.number("luck.ss_at")
  widgets.write(document, "luck-ss-text", "luck.ss_count", { count = since, total = at })
  for pillar = 0, Pillars - 1 do
    local element = widgets.show(document, "luck-ss-" .. pillar, pillar < at)
    element:set_property("left", dp(pillar * PillarPitch))
    element:set_property("height", dp(LowPillar + ss_chance(pillar) / 100 * PillarRoom))
    element:set_class("on", pillar < since)
    element:set_class("rising", pillar + 1 >= from)
  end
  document:get("luck-first"):set_text("1")
  widgets.write(document, "luck-rises", "luck.rises", { count = from })
  document:get("luck-at"):set_text(tostring(at))
end

local function draw_luck(document, pack)
  widgets.write(document, "luck-title", "luck.title", { pack = widgets.pack_name(pack) })
  local lucky = widgets.number("luck.ss_at") > 0
  document:get("luck"):set_class("lucky", lucky)
  local wins = widgets.number("duel_wins")
  widgets.write(document, "luck-won", wins > 0 and "won_note")
  widgets.write(
    document,
    "luck-wins",
    wins > 0 and "won_wins",
    { count = widgets.number("duels_won"), total = wins }
  )
  widgets.show(document, "luck-wins-bar", wins > 0)
  widgets.fill(
    document,
    "luck-wins-bar",
    0,
    wins > 0 and widgets.number("duels_won") / wins * 100 or 0
  )
  if not lucky then
    return
  end
  rack.draw_s(document, "luck-s", "luck-s-text")
  draw_ss(document)
  cards.place(document, 0, 856, 341, 102, {})
  document:get("luck-card"):set_text(cards.name(0))
  local sure = widgets.flag("luck.featured_sure")
  widgets.write(document, "luck-sure", sure and "luck.sure" or "luck.open")
  widgets.write(document, "luck-why", sure and "luck.sure_why" or "luck.open_why")
end

function inside.draw_pack(document)
  local pack = widgets.chosen_pack()
  local prefix = "pack." .. widgets.number("pack.cursor") .. "."
  widgets.header(
    document,
    t("card_market.pack_title", { pack = widgets.pack_name(pack) }),
    t("card_market.set." .. pack)
  )
  widgets.choose_class(document:get("hero-light"), "set-", widgets.Sets, pack)
  widgets.pack_picture(document, "hero", pack, "hero")
  draw_contents(document)
  draw_recent(document)
  draw_luck(document, pack)
  rack.draw_amounts(document, "order")
  if widgets.number("amount.0.packs") > 0 then
    stock.draw_line(document)
  else
    document:get("notes-stock"):set_text("")
  end
  widgets.write(document, "notes-owned", "have_cards", {
    owned = widgets.number(prefix .. "owned"),
    total = widgets.number(prefix .. "total"),
  })
  widgets.write(
    document,
    "notes-spares",
    widgets.number("always_new") > 0 and "new_note" or "spares_note"
  )
  rack.hints(document, {
    count = 5,
    widgets.number("amount.0.packs") > 0 and { "nav_left", "amount", nil, "nav_right" } or nil,
    rack.confirm_hint({ "confirm", "buy" }),
    { "card_look", "odds" },
    { "menu", "cards" },
    { "cancel", "back" },
  })
end

-- A chance as the table writes it: tenths only when there are.
local function chance(tenths)
  if tenths == 0 then
    return Dash
  end
  local whole = math.floor(tenths / 10)
  if tenths % 10 == 0 then
    return t("card_market.percent", { value = whole })
  end
  return t("card_market.percent.tenth", { whole = whole, tenth = tenths % 10 })
end

local function draw_row(document, row, name, tenths, best)
  local id = "odds-row-" .. row
  widgets.show(document, id, name ~= nil)
  if not name then
    return
  end
  document:get(id):set_class("best", best == true)
  document:get(id .. "-name"):set_text(name)
  for rarity = 0, widgets.Rarities - 1 do
    document:get(id .. "-" .. rarity):set_text(chance(tenths(rarity)))
  end
end

local function draw_table(document)
  local row = 0
  local function add(name, tenths, best)
    draw_row(document, row, name, tenths, best)
    row = row + 1
  end
  for _, group in ipairs(groups()) do
    add(group_name(group), function(rarity)
      return group.odds[rarity] * 10
    end)
  end
  local odds, last = rack.last_odds()
  if last then
    add(t("card_market.card_number", { number = last }), function(rarity)
      return odds[rarity] * 10
    end)
    add(t("card_market.odds.best"), function(rarity)
      return widgets.number("long.pack." .. rarity)
    end, true)
    add(t("card_market.odds.all"), function(rarity)
      return widgets.number("long.card." .. rarity)
    end)
  end
  for rest = row, Rows - 1 do
    draw_row(document, rest, nil)
  end
end

local function draw_rules(document)
  local lucky = widgets.number("luck.ss_at") > 0
  for rule = 0, 3 do
    widgets.show(document, "odds-rule-" .. rule, lucky)
  end
  widgets.show(document, "rules-kept", lucky)
  widgets.show(document, "rules-title", lucky)
  widgets.write(
    document,
    "odds-rule-0-text",
    "odds.rule_s",
    { count = widgets.number("luck.s_within") }
  )
  widgets.write(document, "odds-rule-1-text", "odds.rule_ss", {
    from = widgets.number("luck.ss_from"),
    at = widgets.number("luck.ss_at"),
  })
  widgets.write(document, "odds-rule-2-text", "featured_half")
  widgets.write(document, "odds-rule-3-text", "odds.rule_next")
end

local function draw_note(document, note, packs, reached)
  local element = widgets.show(document, "curve-note-" .. note, packs ~= nil)
  if packs then
    element:set_text(
      t("card_market.odds.reached", { value = math.floor(reached + 0.5), count = packs })
    )
    element:set_property("right", dp(CurveWidth - ColumnLeft - packs * ColumnPitch))
    element:set_property("top", dp(CurveTop + CurveHeight * (1 - reached / 100) - 26))
  end
end

-- How likely an SS is to have come by each pack.
local function draw_curve(document)
  local at, from = widgets.number("luck.ss_at"), widgets.number("luck.ss_from")
  widgets.show(document, "curve", at > 0)
  if at <= 0 then
    return
  end
  for line = 0, CurveLines - 1 do
    local share = line / (CurveLines - 1)
    local top = CurveTop + CurveHeight * (1 - share)
    document:get("curve-line-" .. line):set_property("top", dp(top))
    local mark = document:get("curve-mark-" .. line)
    mark:set_property("top", dp(top - 11))
    mark:set_text(t("card_market.percent", { value = math.floor(share * 100) }))
  end
  local none, notes = 1, {}
  for column = 0, Columns - 1 do
    none = none * (1 - ss_chance(column) / 100)
    local reached = (1 - none) * 100
    local element = widgets.show(document, "column-" .. column, column < at)
    element:set_property("left", dp(ColumnLeft + column * ColumnPitch))
    element:set_property("top", dp(CurveTop + CurveHeight * none))
    element:set_property("height", dp(CurveHeight * (1 - none)))
    element:set_class("rising", column + 1 >= from)
    if column + 1 == 10 or column + 1 == from or column + 1 == at then
      notes[#notes + 1] = { column + 1, reached }
    end
  end
  for note = 0, 2 do
    local values = notes[note + 1] or {}
    draw_note(document, note, values[1], values[2])
  end
  for index, pack in ipairs(CurvePacks) do
    local element = document:get("curve-pack-" .. index - 1)
    element:set_text(tostring(pack))
    element:set_property("left", dp(ColumnLeft + (pack - 1) * ColumnPitch - 13))
  end
end

function inside.draw_odds(document)
  local pack = widgets.chosen_pack()
  widgets.header(
    document,
    t("card_market.odds.title"),
    t("card_market.pack_title", { pack = widgets.pack_name(pack) })
  )
  draw_table(document)
  draw_rules(document)
  draw_curve(document)
  widgets.hints(document, { { "cancel", "back" } })
end
