-- What every view of the pack shop writes with: numbers and texts of card_market.*, the bars, the
-- pictures of a pack and the keys at the foot (document.rml).

widgets = {}

widgets.Rarities = 4
local Hints = 6
local StageWidth, StageHeight = 1280, 720
local OwnArt = "/ui/card_market/art/"

function widgets.setting(name)
  return ui.setting("card_market." .. name)
end

function widgets.text(name)
  return widgets.setting(name) or ""
end

function widgets.flag(name)
  return widgets.setting(name) == true
end

function widgets.number(name)
  return card_face.number("card_market." .. name)
end

-- A number with its thousands apart.
function widgets.thousands(value)
  local digits = tostring(value)
  while true do
    local spaced, changes = digits:gsub("^(%-?%d+)(%d%d%d)", "%1 %2")
    digits = spaced
    if changes == 0 then
      return digits
    end
  end
end

function widgets.show(document, id, shown)
  local element = document:get(id)
  element:set_class("hidden", not shown)
  return element
end

-- Writes a text of the screen's own file with its values.
function widgets.write(document, id, key, values)
  document:get(id):set_text(key and t("card_market." .. key, values or {}) or "")
end

function widgets.percent(share)
  return string.format("%.1f%%", math.max(0, math.min(100, share)))
end

function widgets.fill(document, id, part, share)
  document:get(id .. "-" .. part):set_property("width", widgets.percent(share))
end

-- Exactly one of a list of classes: prefix .. value.
function widgets.choose_class(element, prefix, values, value)
  for _, other in ipairs(values) do
    element:set_class(prefix .. other, other == value)
  end
end

widgets.Sets = { "fire", "ice", "nature", "darkness", "rare", "story", "classic", "champion" }
widgets.RarityNumbers = { 0, 1, 2, 3 }

function widgets.sign(document, id, set)
  widgets.choose_class(document:get(id), "sign-", widgets.Sets, set)
end

function widgets.rarity_icon(document, id, rarity)
  widgets.choose_class(document:get(id), "rarity-", widgets.RarityNumbers, rarity)
end

-- A pack's picture: front, hero (nearly the same, larger), body and strip (the torn halves), from
-- the content or the plain one of its colour.
function widgets.pack_picture(document, id, pack, part)
  local folder = widgets.text("art")
  if folder == "" then
    folder = OwnArt
    part = part == "hero" and "front" or part
  end
  document:get(id):set_property(
    "decorator",
    "image(" .. folder .. pack .. "_" .. part .. ".png?downscale=smooth contain)"
  )
end

function widgets.trophy(document, id)
  local folder = widgets.text("art")
  folder = folder ~= "" and folder or OwnArt
  document
    :get(id)
    :set_property("decorator", "image(" .. folder .. "trophy.png?downscale=smooth contain)")
end

function widgets.pack_name(id)
  return t("card_market.pack." .. id)
end

-- The id of the chosen pack.
function widgets.chosen_pack()
  return widgets.text("pack." .. widgets.number("pack.cursor") .. ".id")
end

local Arrows = { "left", "right", "up", "down" }

-- Escape leaves the shop as the cancel action does, and is the key to tell on a keyboard.
local function told(action)
  if action == "cancel" and ui.prompt("settings") == t("prompt.key.escape") then
    return "settings"
  end
  return action
end

-- The key of an action, with the arrow keys drawn instead of named.
local function draw_key(element, action)
  local key = told(action)
  element:set_prompt(key)
  local shown = ui.prompt(key)
  for _, arrow in ipairs(Arrows) do
    local drawn = shown == t("prompt.key." .. arrow)
    element:set_class("arrow-" .. arrow, drawn)
    if drawn then
      element:set_text("")
    end
  end
end

-- The keys at the foot: { action, text, values } or { first action, text, values, second action }.
function widgets.hints(document, list)
  for slot = 0, Hints - 1 do
    local hint = list[slot + 1]
    widgets.show(document, "hint-" .. slot, hint ~= nil)
    if hint then
      draw_key(document:get("hint-" .. slot .. "-key"), hint[1])
      local second = widgets.show(document, "hint-" .. slot .. "-second", hint[4] ~= nil)
      if hint[4] then
        draw_key(second, hint[4])
        key_pair.show_once(document, "hint-" .. slot .. "-second", hint[1], hint[4])
      end
      widgets.write(document, "hint-" .. slot .. "-text", "hint." .. hint[2], hint[3])
    end
  end
end

-- The window at the top: what this is and a line under it.
function widgets.header(document, title, text)
  document:get("top-title"):set_text(title)
  document:get("top-text"):set_text(text)
end

function widgets.place()
  local place = widgets.text("place")
  return place ~= "" and t(place) or ""
end

-- Keeps the stage as large as the window allows.
function widgets.fit(document)
  local width, height = screen_fit.room(document:get("scrim"))
  local transform = string.format("scale(%.4f)", math.min(width / StageWidth, height / StageHeight))
  local stage = document:get("stage")
  if width > 0 and stage:attribute("data-fit") ~= transform then
    stage:set_attribute("data-fit", transform)
    stage:set_property("transform", transform)
  end
end
