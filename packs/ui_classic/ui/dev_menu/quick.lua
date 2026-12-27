-- The first page: what is used most, each with its value now.

dev_quick = {}

local MoneyMost = 999999

local ids = {}
for _, id in ipairs({
  "day-back",
  "day-next",
  "day-five",
  "cup",
  "dawn",
  "noon",
  "night",
  "hour-next",
  "money-less-10000",
  "money-less-1000",
  "money-more-1000",
  "money-more-10000",
  "money-full",
  "speed-1",
  "speed-2",
  "speed-4",
  "speed-8",
  "speed-16",
  "heal",
  "best",
  "sleep",
  "toilet",
  "again",
}) do
  ids[#ids + 1] = "quick-" .. id
end

function dev_quick.ids()
  return ids
end

function dev_quick.first()
  return "quick-day-next"
end

function dev_quick.money_text()
  return t("dev_menu.money_set", { bits = dev_facts.grouped(dev_facts.number("money")) })
end

local function set_money(amount)
  local money = math.max(0, math.min(MoneyMost, amount))
  local line = string.format('story_set("money %d")', money)
  dev_facts.run({ line }, dev_quick.money_text)
end

-- Money's buttons say how much they take or give in their id.
local function press_money(id)
  local sign, amount = string.match(id, "^money%-(%a+)%-(%d+)$")
  if sign ~= nil then
    set_money(dev_facts.number("money") + (sign == "less" and -1 or 1) * tonumber(amount))
  elseif id == "money-full" then
    set_money(MoneyMost)
  end
  return sign ~= nil or id == "money-full"
end

function dev_quick.press(document, id)
  if id == "again" then
    if dev_facts.last ~= nil then
      dev_facts.last.go()
    end
  elseif not press_money(id) and dev_values.press(document, id) == nil then
    dev_calendar.press(document, id)
  end
  refresh_menu()
end

function dev_quick.refresh(document)
  local write = dev_facts.write
  dev_calendar.write_steps(document, "quick-")
  write(document, "card-day-value", dev_calendar.date_text())
  write(document, "card-hour-value", dev_facts.time())
  write(document, "card-money-value", dev_facts.grouped(dev_facts.number("money")))
  write(document, "card-speed-value", "x" .. dev_facts.number("clock_speed"))
  for _, amount in ipairs({ 1000, 10000 }) do
    write(document, "quick-money-less-" .. amount .. "-text", "-" .. dev_facts.grouped(amount))
    write(document, "quick-money-more-" .. amount .. "-text", "+" .. dev_facts.grouped(amount))
  end
  local name = dev_values.partner_name()
  write(document, "card-partner-name", name)
  write(document, "card-partner-value", dev_values.partner_level())
  dev_facts.face(document, "quick-face", "quick-letter", dev_facts.text("partner.species"), name)
  local last = dev_facts.last
  write(document, "card-again-value", last ~= nil and last.name or t("dev_menu.nothing_yet"))
  document:get("quick-again"):set_class("off", last == nil)
end
