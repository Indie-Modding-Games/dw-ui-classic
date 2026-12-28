-- Opening packs (the sealed pack, the torn one, its cards face down and the SS on its own) and what
-- the purchase gave: one pack's cards in a row, or all of several packs' by rarity.

opening = {}

local Common, Rare, Special, Best = 0, 1, 2, 3
local TearWidth = 310.7
local FullRow = 5
local GroupOf = { [Best] = 0, [Special] = 1, [Rare] = 2, [Common] = 3 }

function opening.back_of(pack)
  for set = 0, widgets.number("album.set.count") - 1 do
    if widgets.text("album.set." .. set .. ".id") == pack then
      return widgets.text("album.set." .. set .. ".back")
    end
  end
  return "book"
end

local function draw_sealed(document, pack)
  widgets.pack_picture(document, "body", pack, "hero")
  local tear = widgets.number("open.tear")
  document:get("tear-done"):set_property("width", string.format("%.1fdp", TearWidth * tear / 100))
  widgets.hints(document, { { "confirm", "tear" }, { "menu", "skip" } })
end

local function draw_torn(document, pack)
  widgets.pack_picture(document, "body", pack, "body")
  widgets.pack_picture(document, "strip", pack, "strip")
  widgets.hints(document, { { "menu", "skip" } })
end

-- A fan of cards, the last one larger and higher: face down until they are turned.
local function draw_backs(document, pack)
  local count, cursor, back = cards.count(), cards.cursor(), opening.back_of(pack)
  for slot = 0, count - 1 do
    local place = slot - (count - 1) / 2
    local big = slot == count - 1
    local width = big and 193.3 or 176
    local turned = cards.flag(slot, "marked")
    cards.place(
      document,
      slot,
      640 + place * 212 - width / 2 + (big and 9 or 0),
      207 + place * place * 9.3 - (big and 31 or 0),
      width,
      {
        turn = place * 3,
        rim = cards.figure(slot, "rarity"),
        down = not turned and back or nil,
        focused = slot == cursor,
        plain = not turned,
        layer = slot == cursor and 2 or 1,
      }
    )
  end
  widgets.write(document, "opening-title", "opening.backs", { count = count })
  widgets.hints(document, {
    { "nav_left", "choose", nil, "nav_right" },
    { "confirm", "turn" },
    { "card_redraw", "turn_all" },
    { "menu", "skip" },
  })
end

local function draw_shown(document)
  local slot = cards.cursor()
  cards.place(document, slot, 466.7, 78.7, 346.7, { rim = Best, plain = true })
  document:get("shown-name"):set_text(cards.name(slot))
  local new = cards.flag(slot, "new")
  widgets.write(
    document,
    "shown-new",
    new and "opening.new" or "have",
    { count = cards.figure(slot, "copies") }
  )
  widgets.write(
    document,
    "shown-text",
    cards.flag(slot, "featured") and "opening.featured" or "opening.other"
  )
  widgets.hints(document, { { "confirm", "next" } })
end

function opening.draw(document, stage)
  local pack = widgets.chosen_pack()
  local number, packs = widgets.number("open.pack"), widgets.number("open.packs")
  local count = number > packs and "tag.box" or "opening.count"
  widgets.write(
    document,
    "opening-count",
    packs > 1 and stage ~= "shown" and count,
    { pack = number, packs = packs }
  )
  if stage == "sealed" then
    draw_sealed(document, pack)
  elseif stage == "torn" then
    draw_torn(document, pack)
  elseif stage == "backs" then
    draw_backs(document, pack)
  else
    draw_shown(document)
  end
end

local function label_card(document, slot, left, top, width)
  local copies = cards.figure(slot, "copies")
  if cards.flag(slot, "new") then
    cards.label(document, left, top, width, "new", t("card_market.tag.new"))
  elseif copies > widgets.number("keep") and not cards.is_classic(slot) then
    cards.label(document, left, top, width, "spare", t("card_market.tag.spare"))
  else
    cards.label(document, left, top, width, "have", t("card_market.have", { count = copies }))
  end
end

-- How far the next prize of the collection is, or the one just reached.
local function prize_text()
  local step = widgets.text("result.step")
  if step ~= "" then
    return t("card_market.result.prize", { prize = t("card_market.prize." .. step) })
  end
  local owned = widgets.number("album.owned")
  for index = 0, widgets.number("album.step.count") - 1 do
    local wanted = widgets.number("album.step." .. index .. ".cards")
    if owned < wanted then
      return t("card_market.result.next", { count = wanted - owned })
    end
  end
  return ""
end

local function draw_progress(document, pack)
  local before, after, total =
    widgets.number("result.before"), widgets.number("result.after"), widgets.number("result.total")
  widgets.write(document, "gave-title", "result.progress", {
    pack = widgets.pack_name(pack),
    before = before,
    after = after,
    total = total,
  })
  widgets.choose_class(document:get("gave-bar"), "set-", widgets.Sets, pack)
  widgets.fill(document, "gave-bar", 0, total > 0 and before / total * 100 or 0)
  widgets.fill(document, "gave-bar", 1, total > 0 and (after - before) / total * 100 or 0)
end

-- The key that puts the chosen card in the deck the duels play, for a card a deck may have.
local function deck_hint()
  local fits = widgets.flag("deck") and cards.figure(cards.cursor(), "in_deck") >= 0
  return fits and { "menu", "deck" } or nil
end

function opening.draw_opened(document)
  local pack, count = widgets.chosen_pack(), cards.count()
  for slot = 0, count - 1 do
    local big = count == FullRow and slot == count - 1
    local width = big and 260 or 184
    local left = big and 841.3
      or 640 - count * 98.7 + slot * 197.3 - (count == FullRow and 109.3 or 0)
    local top = big and 100 or 172
    cards.place(document, slot, left, top, width, {
      rim = big and cards.figure(slot, "rarity") or nil,
      focused = slot == cards.cursor(),
    })
    label_card(document, slot, left, top + width * 1.36 + 12, width)
    if cards.flag(slot, "shiny") then
      cards.label(document, left, top - 34, width, "have", t("card_market.tag.shiny"))
    end
  end
  for _, group in pairs(GroupOf) do
    widgets.show(document, "group-" .. group, false)
  end
  document:get("gave"):set_class("lucky", widgets.number("luck.ss_at") > 0)
  local came = t(
    "card_market.result.cards",
    { count = widgets.number("result.cards"), new = widgets.number("result.new") }
  )
  widgets.header(document, widgets.family_name(pack), widgets.pack_name(pack) .. " · " .. came)
  draw_progress(document, pack)
  document:get("gave-side"):set_text(prize_text())
  rack.write_s(document, "gave-left")
  local at = widgets.number("luck.ss_at")
  widgets.write(
    document,
    "gave-middle",
    at > 0 and "luck.ss_count",
    { count = widgets.number("luck.since_ss"), total = at }
  )
  widgets.write(
    document,
    "gave-right",
    at > 0 and (widgets.flag("luck.featured_sure") and "luck.sure" or "luck.open")
  )
  rack.hints(document, {
    count = 5,
    { "nav_left", "choose", nil, "nav_right" },
    rack.confirm_hint({
      "confirm",
      "another",
      { price = widgets.thousands(widgets.number("amount.0.price")) },
    }),
    { "card_look", "look" },
    deck_hint(),
    { "cancel", "shop" },
  })
end

-- The rarities of a haul, each in its panel (views.rcss): how wide its cards are, where they start
-- and how many fit in a row.
local function haul_places(has_best)
  return {
    [Best] = { left = 32, top = 141, width = 150, room = 198, row = 9, step = 0 },
    [Special] = {
      left = has_best and 270 or 32,
      top = 141,
      width = 150,
      room = has_best and 278 or 516,
      row = 9,
      step = 0,
    },
    [Rare] = { left = 764, top = 141, width = 70.7, room = 484, row = 0, step = 105.3 },
    [Common] = { left = 32, top = 447, width = 52, room = 1216, row = 99, step = 0 },
  }
end

local function draw_group(document, rarity, slots, place)
  local group = GroupOf[rarity]
  widgets.show(document, "group-" .. group, #slots > 0)
  if #slots == 0 then
    return
  end
  local total = 0
  local row = place.row > 0 and place.row or math.max(6, math.ceil(#slots / 2))
  local shown = math.min(#slots, row)
  local pitch = math.min(place.width * 1.09, (place.room - place.width) / math.max(1, shown - 1))
  for index, slot in ipairs(slots) do
    local column, line = (index - 1) % row, math.floor((index - 1) / row)
    local left, top = place.left + column * pitch, place.top + line * place.step
    total = total + cards.figure(slot, "count")
    local on = slot == cards.cursor()
    cards.place(document, slot, left, top, place.width, {
      rim = rarity >= Special and rarity or nil,
      focused = on,
      layer = on and 3 or 1,
    })
    if widgets.flag("result.box") and slot == cards.count() - 1 then
      cards.label(
        document,
        left,
        top + place.width * 1.36 + 6,
        place.width,
        "box",
        t("card_market.tag.box")
      )
    end
  end
  widgets.rarity_icon(document, "group-" .. group .. "-rarity", rarity)
  widgets.write(document, "group-" .. group .. "-text", "result.group", {
    rarity = t("card_market.rarity." .. rarity),
    count = total,
  })
  widgets.write(
    document,
    "group-" .. group .. "-note",
    total > #slots and "result.distinct",
    { count = #slots }
  )
end

function opening.draw_haul(document)
  local pack = widgets.chosen_pack()
  local slots = { [Common] = {}, [Rare] = {}, [Special] = {}, [Best] = {} }
  for slot = 0, cards.count() - 1 do
    local list = slots[cards.figure(slot, "rarity")]
    list[#list + 1] = slot
  end
  local places = haul_places(#slots[Best] > 0)
  document:get("group-1"):set_class("beside", #slots[Best] > 0)
  for rarity = Common, Best do
    draw_group(document, rarity, slots[rarity], places[rarity])
  end
  local box = widgets.flag("result.box")
  widgets.header(
    document,
    t(box and "card_market.box_title" or "card_market.packs_title", {
      pack = widgets.pack_name(pack),
      count = widgets.number("result.packs"),
    }),
    t(
      "card_market.result.cards",
      { count = widgets.number("result.cards"), new = widgets.number("result.new") }
    )
  )
  draw_progress(document, pack)
  document:get("gave"):set_class("lucky", false)
  document:get("gave-side"):set_text(prize_text())
  local spares = widgets.number("result.spares")
  widgets.write(document, "gave-left", "result.spares", { count = spares })
  widgets.write(document, "gave-middle", spares > 0 and "result.worth", {
    points = widgets.number("result.spare_points"),
    bits = widgets.number("result.spare_bits"),
  })
  widgets.write(document, "gave-right", "result.whole", {
    owned = widgets.number("album.owned"),
    total = widgets.number("album.total"),
  })
  rack.hints(document, {
    count = 5,
    { "nav_left", "choose", nil, "nav_right" },
    { "card_look", "look" },
    deck_hint(),
    { "confirm", "next" },
    { "cancel", "shop" },
  })
end
