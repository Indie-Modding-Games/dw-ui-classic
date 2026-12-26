-- The pack shop's rack: the packs of this shop on their shelf, with the one in hand larger, what
-- each costs and how much of it the player has, a summary of the one in hand and the amounts.

rack = {}

local Packs = 8
local Amounts = 3
local Centre, Shelf = 640, 482.7
local WidestPitch, Room = 176, 1206
local SmallPack, ChosenPack = 205, 301
-- A pack's picture has air round the pack: the pack's share of its height, where its foot is, and
-- the picture's shape.
local PackShare, PackFoot, PictureShape = 0.83, 0.925, 0.7
local PriceWidth, ChosenPriceWidth = 150.7, 166.7
local LuckBoxes = 5

local function dp(value)
  return string.format("%.1fdp", value)
end

local function draw_pack(document, slot, count, chosen)
  local on = slot == chosen
  local prefix = "pack." .. slot .. "."
  local id = widgets.text(prefix .. "id")
  local price, free = widgets.number(prefix .. "price"), widgets.number(prefix .. "free")
  local pitch = math.min(WidestPitch, Room / count)
  local centre = Centre + (slot - (count - 1) / 2) * pitch
  local height = (on and ChosenPack or SmallPack) / PackShare
  local width = height * PictureShape
  local element = document:get("pack-" .. slot)
  widgets.choose_class(element, "set-", widgets.Sets, id)
  element:set_class("on", on)
  element:set_class("locked", price == 0 and free == 0)
  element:set_property("left", dp(centre - width / 2))
  element:set_property("top", dp(Shelf + 2 - height * PackFoot))
  element:set_property("width", dp(width))
  element:set_property("height", dp(height))
  element:set_property("z-index", on and "2" or "1")
  widgets.pack_picture(document, "pack-" .. slot .. "-art", id, "front")

  local tag = document:get("price-" .. slot)
  tag:set_class("won", price == 0)
  tag:set_class("on", on)
  tag:set_property("left", dp(centre - (on and ChosenPriceWidth or PriceWidth) / 2))
  widgets.show(document, "price-" .. slot .. "-coin", price > 0 and free == 0)
  document:get("price-" .. slot .. "-text"):set_text(
    free > 0 and t("card_market.free", { count = free })
      or price > 0 and widgets.thousands(price)
      or t("card_market.won")
  )
  widgets.write(document, "price-" .. slot .. "-owned", "owned", {
    owned = widgets.number(prefix .. "owned"),
    total = widgets.number(prefix .. "total"),
  })
end

local function draw_set(document, prefix, id)
  widgets.sign(document, "info-sign", id)
  widgets.write(document, "info-name", "set." .. id)
  widgets.write(document, "info-inside", "inside", { count = widgets.number("size") })
  local owned, total = widgets.number(prefix .. "owned"), widgets.number(prefix .. "total")
  widgets.choose_class(document:get("info-bar"), "set-", widgets.Sets, id)
  widgets.fill(document, "info-bar", 0, total > 0 and owned / total * 100 or 0)
  widgets.write(
    document,
    "info-missing",
    owned < total and "missing" or "complete_set",
    { count = total - owned }
  )
end

-- The odds of the pack's last card, or of any of them when it has no last one.
function rack.last_odds()
  local odds, any = {}, false
  for rarity = 0, widgets.Rarities - 1 do
    odds[rarity] = widgets.number("last." .. rarity)
    any = any or odds[rarity] > 0
  end
  if any then
    return odds, widgets.number("size")
  end
  for rarity = 0, widgets.Rarities - 1 do
    odds[rarity] = widgets.number("slot.0.chance." .. rarity)
  end
  return odds, nil
end

function rack.draw_odds(document, id, odds)
  for rarity = 0, widgets.Rarities - 1 do
    widgets.show(document, id .. "-" .. rarity, odds[rarity] > 0)
    widgets.write(document, id .. "-" .. rarity .. "-text", "percent", { value = odds[rarity] })
  end
end

-- The words for how many packs are left until a sure S.
function rack.write_s(document, id)
  local within = widgets.number("luck.s_within")
  local left = within - widgets.number("luck.since_s")
  widgets.write(
    document,
    id,
    within > 0 and (left <= 1 and "luck.s_now" or "luck.s_within"),
    { count = left }
  )
end

-- The five boxes of the packs without an S and the words for how many are left.
function rack.draw_s(document, id, text)
  local since, within = widgets.number("luck.since_s"), widgets.number("luck.s_within")
  for box = 0, LuckBoxes - 1 do
    widgets.show(document, id .. "-" .. box, box < within):set_class("on", box < since)
  end
  rack.write_s(document, text)
end

local function draw_luck(document)
  local odds, last = rack.last_odds()
  widgets.write(document, "info-last", last and "card_number" or "each_card", { number = last })
  rack.draw_odds(document, "info-odd", odds)
  rack.draw_s(document, "info-s", "info-s-text")
  local since, at = widgets.number("luck.since_ss"), widgets.number("luck.ss_at")
  widgets.show(document, "info-s", at > 0)
  widgets.show(document, "info-ss", at > 0)
  widgets.show(document, "info-s-icon", at > 0)
  widgets.show(document, "info-ss-icon", at > 0)
  widgets.fill(document, "info-ss", 0, at > 0 and since / at * 100 or 0)
  widgets.write(document, "info-ss-text", at > 0 and "luck.ss_count", { count = since, total = at })
end

local function draw_featured(document)
  if cards.count() > 0 then
    cards.place(document, 0, 612, 557, 68, { plain = false })
    document:get("info-featured-name"):set_text(cards.name(0))
    widgets.write(document, "info-featured-kind", "featured")
    widgets.write(
      document,
      "info-featured-sure",
      widgets.flag("luck.featured_sure") and "featured_sure" or "featured_half"
    )
    return
  end
  document:get("info-featured-name"):set_text("")
  local new = widgets.number("always_new") > 0
  local wins = widgets.number("duel_wins")
  widgets.write(document, "info-featured-kind", wins > 0 and "won_note")
  widgets.write(
    document,
    "info-featured-sure",
    new and "new_note" or wins > 0 and "won_wins" or "won_note",
    { count = widgets.number("duels_won"), total = wins }
  )
end

-- What confirm does with the pack in hand, as a hint: opens the ones it was won with, buys it, or
-- nothing for one that is only won.
function rack.confirm_hint(buy)
  local prefix = "pack." .. widgets.number("pack.cursor") .. "."
  if widgets.number(prefix .. "free") > 0 then
    return { "confirm", "open" }
  end
  return widgets.number(prefix .. "price") > 0 and buy or nil
end

-- The keys at the foot, without the ones that do nothing now.
function rack.hints(document, list)
  local kept = {}
  for slot = 1, list.count do
    kept[#kept + 1] = list[slot]
  end
  widgets.hints(document, kept)
end

-- One of the amounts to buy, in the rack (amount) or with the pack up close (order).
function rack.draw_amounts(document, id)
  local cursor = widgets.number("amount.cursor")
  for amount = 0, Amounts - 1 do
    local prefix = "amount." .. amount .. "."
    local packs = widgets.number(prefix .. "packs")
    local name = id .. "-" .. amount
    local element = widgets.show(document, name, packs > 0)
    local box = amount == Amounts - 1
    element:set_class("on", amount == cursor)
    local wait = packs > 0 and stock.wait(packs) or nil
    element:set_class("off", wait ~= nil or not widgets.flag(prefix .. "enough"))
    element:set_class("waits", wait ~= nil)
    element:set_class("boxed", box)
    widgets.write(
      document,
      name .. "-name",
      box and "amount.box" or (packs == 1 and "amount.one" or "amount.many"),
      { count = packs }
    )
    widgets.show(document, name .. "-extra", box and not wait)
    widgets.write(document, name .. "-wait", wait and "shelf.wait", { count = wait })
    document:get(name .. "-price"):set_text(widgets.thousands(widgets.number(prefix .. "price")))
  end
end

local Notes = {
  "no_money",
  "empty_spares",
  "won_only",
  "no_stock",
  "no_points",
  "exchanged",
  "in_deck",
}

function rack.draw_note(document)
  local note = widgets.text("note")
  local shown = false
  for _, name in ipairs(Notes) do
    shown = shown or name == note
  end
  widgets.show(document, "note", shown)
  widgets.write(document, "note", shown and "note." .. note)
end

function rack.draw(document)
  local count, chosen = widgets.number("pack.count"), widgets.number("pack.cursor")
  for slot = 0, Packs - 1 do
    widgets.show(document, "pack-" .. slot, slot < count)
    widgets.show(document, "price-" .. slot, slot < count)
    if slot < count then
      draw_pack(document, slot, count, chosen)
    end
  end
  widgets.header(document, t("card_market.title"), widgets.place())
  draw_set(document, "pack." .. chosen .. ".", widgets.chosen_pack())
  draw_luck(document)
  draw_featured(document)
  rack.draw_amounts(document, "amount")
  stock.draw(document)
  rack.hints(document, {
    count = 6,
    { "nav_left", "pack", nil, "nav_right" },
    widgets.number("amount.0.packs") > 0 and { "nav_up", "amount", nil, "nav_down" } or nil,
    rack.confirm_hint({ "confirm", "buy" }),
    { "card_look", "inside" },
    { "menu", "cards" },
    { "cancel", "leave" },
  })
end
