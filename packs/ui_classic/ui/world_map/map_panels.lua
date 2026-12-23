-- The panels the player opens over the world map: the legend, the filters and the search, with the
-- way to the goal and the line that shows for a moment.

map_panels = {}

local FilterSlots = 13
local ResultSlots = 7
local LetterSlots = 28
local NoticeSeconds = 2.2
local CaretSeconds = 0.5

local whole, is, show, write = map_text.whole, map_text.is, map_text.show, map_text.write

local function draw_filters(document)
  show(document, "filters", is("world_map.filters_open"))
  map_text.rows(document, "filter-", FilterSlots, whole("world_map.filters"), function(element, row)
    local prefix = "world_map.filter." .. row .. "."
    local service = ui.setting(prefix .. "id")
    map_text.wear(element, "filter-" .. row, service)
    element:set_class("on", is(prefix .. "on"))
    element:set_class("focus", is(prefix .. "focus"))
    document:get("filter-name-" .. row):set_text(t("world_map.service." .. service))
    document:get("filter-count-" .. row):set_text(tostring(whole(prefix .. "count")))
  end)
end

-- The letters to write with, for who has no keyboard.
local function draw_letters(document, text)
  local shown = ui.device() == "gamepad"
  show(document, "letters", shown)
  show(document, "letter-erase", text ~= "")
  local count = shown and whole("world_map.letters") or 0
  map_text.rows(document, "letter-", LetterSlots, count, function(element, row)
    local prefix = "world_map.letter." .. row .. "."
    local letter = ui.setting(prefix .. "text")
    element:set_text(letter == " " and "_" or letter)
    element:set_class("focus", is(prefix .. "focus"))
  end)
end

local function draw_search(document)
  local shown = is("world_map.search_open")
  show(document, "search", shown)
  local text = ui.setting("world_map.search_text") or ""
  local results = whole("world_map.results")
  local line = document:get("search-text")
  line:set_text(text ~= "" and text or t("world_map.search_prompt"))
  line:set_class("prompt", text == "")
  draw_letters(document, text)
  show(document, "search-none", text ~= "" and results == 0)
  map_text.rows(document, "result-", ResultSlots, results, function(element, row)
    local prefix = "world_map.result." .. row .. "."
    element:set_class("focus", is(prefix .. "focus"))
    document:get("result-name-" .. row):set_text(map_text.name(prefix .. "name"))
    local zone = map_text.behind(prefix .. "zone")
    document:get("result-zone-" .. row):set_text(zone ~= "" and zone or t("world_map.level_zone"))
  end)
end

local function route_steps()
  local steps = whole("world_map.route_steps")
  local text =
    t(steps == 1 and "world_map.route_step" or "world_map.route_steps", { count = steps })
  for _, kind in ipairs(map_text.words(ui.setting("world_map.route_kinds"))) do
    text = text .. " · " .. t("world_map.way." .. kind)
  end
  return text
end

local function draw_route(document)
  local shown = is("world_map.route")
  show(document, "route", shown)
  if shown then
    document:get("route-name"):set_text(map_text.name("world_map.route_key"))
    document:get("route-steps"):set_text(route_steps())
  end
end

local notices, left = nil, 0

local function draw_notice(document)
  local count = whole("world_map.notices")
  if notices ~= nil and count ~= notices then
    left = NoticeSeconds
    write(document, "notice", map_text.behind("world_map.notice"))
  end
  notices = count
end

function map_panels.open(document)
  notices, left = nil, 0
  show(document, "notice", false)
end

function map_panels.draw(document)
  local legend = is("world_map.legend_open") and ui.setting("world_map.level") ~= "world"
  show(document, "legend", legend)
  show(document, "legend-below", is("world_map.below"))
  draw_filters(document)
  draw_search(document)
  draw_route(document)
  draw_notice(document)
end

local blink = 0

function map_panels.tick(document, seconds)
  blink = (blink + seconds) % (2 * CaretSeconds)
  document:get("search-caret"):set_class("off", blink > CaretSeconds)
  if left > 0 then
    left = left - seconds
    show(document, "notice", left > 0)
  end
end
