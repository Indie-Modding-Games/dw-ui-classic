-- The style group of the options page's game tab (apps/docs/modules/apps/game.md, «In-game
-- options»): Style, a row that puts every row of the group on the classic or the retail side at
-- once, those rows under it, and beside the list the same thing in both styles for a row that has
-- pictures. Style keeps no setting: it reads what the rows add up to (options.style).

option_styles = {}

local sides = { "classic", "retail" }

option_styles.entry = {
  id = "style",
  tab = "game",
  label = "pause_menu.style",
  help = "pause_menu.help.style",
  kind = "list",
  original = "classic",
  value = function()
    return options.style()
  end,
  text = function()
    return t("pause_menu.style." .. options.style())
  end,
  -- A mix goes to the side the arrow points at; it is no choice of its own.
  change = function(step)
    local style = options.style()
    if style == "custom" then
      options.set_style(step < 0 and "classic" or "retail")
    else
      options.set_style(style == "classic" and "retail" or "classic")
    end
  end,
}

-- Whether an entry is one of the group's rows.
function option_styles.holds(entry)
  return entry.classic ~= nil
end

-- Style and the rows of the group whose content is installed, in order; none without such a row.
function option_styles.entries()
  local list = { option_styles.entry }
  for _, entry in ipairs(game_options) do
    if option_styles.holds(entry) and entry.shown() then
      list[#list + 1] = entry
    end
  end
  return #list > 1 and list or {}
end

-- The icons the item row shows in both styles, as the bag names them: a picture of the disc and its
-- rectangle.
local function item_icon(cell, palette)
  local x, y = (cell % 16) * 16, (cell // 16) * 16
  return { "/texture/etcdat/item?palette=" .. palette, string.format("%d %d 16 16", x, y) }
end
local item_icons = {
  item_icon(38, 17),
  item_icon(32, 8),
  item_icon(14, 9),
  item_icon(48, 3),
  item_icon(100, 19),
  item_icon(8, 8),
}

local function draw_items(document, side)
  for index, icon in ipairs(item_icons) do
    local image = document:get("picture-" .. side .. "-item-" .. index)
    disc_art.set(image, icon[1], icon[2], side)
  end
end

-- The row whose pictures an entry shows: its own, or for Style the first of the group with them.
local function pictured(entry)
  local rows = entry == option_styles.entry and option_styles.entries() or { entry }
  for _, row in ipairs(rows) do
    if row.id == "map-art" or row.id == "item-art" then
      return row.id
    end
  end
  return nil
end

-- Draws the pictures of the focused row beside the list, the side in use framed, or hides them: the
-- row's text takes their place there.
function option_styles.draw_pictures(document, entry)
  local row = entry ~= nil and pictured(entry) or nil
  document:get("panel"):set_class("style-pictures", row ~= nil)
  if row == nil then
    return
  end
  local value = pause_options.value(entry)
  for _, side in ipairs(sides) do
    local picture = document:get("picture-" .. side)
    picture:set_class("in-use", value == side)
    picture:set_class("of-items", row == "item-art")
    if row == "item-art" then
      draw_items(document, side)
    else
      document:get("picture-" .. side .. "-map"):set_attribute("src", "/style/map_art/" .. side)
    end
    local name = t("pause_menu.style." .. side)
    document
      :get("picture-" .. side .. "-name")
      :set_text(value == side and t("pause_menu.style.now", { style = name }) or name)
  end
end
