-- The focus on the command strip: the cursor round the hovered icon, the focused command's name
-- under the row, and left and right along the strip.

battle_cursor = {}

local painter = battle_state.painter
local lookup, set_class, set_property = painter.lookup, painter.set_class, painter.set_property
local text = battle_state.text

-- Whether a command of the strip holds the focus.
local function strip_focused(document)
  for index = 0, battle_state.command_count() - 1 do
    if lookup(document, "command-" .. index):has_focus() then
      return true
    end
  end
  return false
end

-- How far the bar's cursor stands off the button it goes round, and the name off the last button.
local cursor_margin = 6
local name_gap = 24

-- The button of the cards bar with the focus, the bag's included, or nil.
local function bar_button(document)
  for _, id in ipairs(battle_strip.order()) do
    local button = lookup(document, id)
    if button:has_focus() then
      return button
    end
  end
  return nil
end

local function dp(value)
  return string.format("%.0fdp", value)
end

-- The cards bar's cursor goes round the focused button, whatever its size.
local function draw_bar_cursor(document, fighting)
  local button = bar_button(document)
  set_class(document, "command-cursor", "hidden", button == nil or not fighting)
  if button == nil then
    return
  end
  local left, top, width, height = button:rect()
  local from_left, from_top = lookup(document, "commands"):rect()
  local places = {
    left = left - from_left - cursor_margin,
    top = top - from_top - cursor_margin,
    width = width + cursor_margin * 2,
    height = height + cursor_margin * 2,
  }
  for property, value in pairs(places) do
    set_property(document, "command-cursor", property, dp(value))
  end
end

-- The Classic strip's cursor stands by its place's class.
local function drop_bar_cursor(document)
  for _, property in ipairs({ "left", "top", "width", "height" }) do
    if painter.kept("command-cursor " .. property) ~= nil then
      painter.changed("command-cursor " .. property, nil)
      lookup(document, "command-cursor"):remove_property(property)
    end
  end
end

-- The cursor round the hovered icon, and its blink; nothing while the battle opens. The game says
-- when the hovered icon shows its second frame (packages/screens: command_menu.hpp).
function battle_cursor.draw(document)
  local count = battle_state.command_count()
  local blink_on = battle.strip().blink
  local cards = battle_strip.cards()
  local hovered = nil
  for index = 0, count - 1 do
    local button = lookup(document, "command-" .. index)
    local focused = button:has_focus() and battle_state.command(index).icon ~= ""
    button:set_class("blink", focused and blink_on)
    if focused then
      hovered = index
    end
  end
  local fighting = battle_state.phase == "fight" or battle_state.picking_stance()
  set_class(document, "command-cursor", "on-bar", cards)
  if cards then
    draw_bar_cursor(document, fighting)
    return
  end
  drop_bar_cursor(document)
  set_class(document, "command-cursor", "hidden", hovered == nil or not fighting)
  if hovered ~= nil then
    local place, up = battle_strip.place(hovered, count)
    painter.swap_class(document, "command-cursor", "frame", place)
    set_class(document, "command-cursor", "up", up)
    set_class(document, "command-cursor", "down", not up)
  end
end

local function reach_text(entry)
  local parts = {}
  if entry.area ~= "" then
    parts[#parts + 1] = text("battle.folder.area." .. entry.area)
  end
  if entry.friendly_fire then
    parts[#parts + 1] = text("battle.folder.friendly_fire")
  end
  return table.concat(parts, ", ")
end

-- What the focused command's name shows: its name, MP cost, whether it is short, why it cannot be
-- ordered and its Folder reach (the last focused command's, as the strip is walked).
local function focused_name(document)
  local shown = { name = "", cost = 0, short = false, problem = "", reach = "" }
  for index = 0, battle_state.command_count() - 1 do
    if lookup(document, "command-" .. index):has_focus() then
      local entry = battle_state.command(index)
      local cost = entry.mp_cost
      local partner = battle_state.fighters[1]
      shown.name = text(entry.label_key)
      shown.cost = cost
      shown.short = not entry.available
        or (cost > 0 and (partner ~= nil and partner.mp or 0) < cost)
      shown.problem = entry.problem_key ~= "" and text(entry.problem_key) or ""
      shown.reach = battle_state.folder.active and reach_text(entry) or ""
    end
  end
  if battle_strip.cards() and lookup(document, "open-bag"):has_focus() then
    shown.name = text("battle.bag.open")
  end
  return shown
end

-- A line under the name, hidden while it is empty.
local function draw_line(document, id, line)
  painter.set_text(document, id, line)
  set_class(document, id, "hidden", line == "")
end

-- A Folder strip's name stands under the focused button.
local function place_name(document)
  for index = 0, battle_state.command_count() - 1 do
    local button = lookup(document, "command-" .. index)
    if button:has_focus() then
      local left, top, width, height = button:rect()
      local from_left, from_top = lookup(document, "commands"):rect()
      local _, _, own = lookup(document, "command-name"):rect()
      local x = left + width / 2 - own / 2 - from_left
      set_property(document, "command-name", "left", string.format("%.0fdp", math.max(0, x)))
      set_property(
        document,
        "command-name",
        "top",
        string.format("%.0fdp", top + height - from_top + 4)
      )
    end
  end
end

-- The cards bar's name follows its last button, on the middle row's line, or under it when it does
-- not fit before Run.
local function place_bar_name(document)
  local from_left, from_top = lookup(document, "commands"):rect()
  local left, top, _, height = lookup(document, "command-row"):rect()
  local _, _, _, line = lookup(document, "command-label"):rect()
  local _, _, width, tall = lookup(document, "command-name"):rect()
  local _, hints = lookup(document, "prompts"):rect()
  local bar_end = battle_strip.bar_end()
  local x = left + bar_end.x + name_gap
  local y = top + height - bar_end.middle - line / 2
  if x + width > left + bar_end.limit then
    x = math.max(left, left + bar_end.limit - width)
    y = math.min(y + (bar_end.tall + line) / 2 + cursor_margin, hints - tall)
  end
  set_property(document, "command-name", "left", dp(x - from_left))
  set_property(document, "command-name", "top", dp(y - from_top))
end

-- Whether the focused button's own words already say all that the name would: a button with a key
-- on it does not. A look that draws icons shows the name all the same.
local function named_on_button(document, shown)
  if shown.problem ~= "" or shown.reach ~= "" then
    return false
  end
  if not battle_strip.cards() then
    return shown.cost == 0
  end
  local button = bar_button(document)
  return button ~= nil and not button:has_class("capped")
end

local function drop_name_place(document)
  for _, property in ipairs({ "left", "top" }) do
    if painter.kept("command-name " .. property) ~= nil then
      painter.changed("command-name " .. property, nil)
      lookup(document, "command-name"):remove_property(property)
    end
  end
end

-- The name of the focused command under the row, as the original names the hovered icon, and a
-- technique's MP cost (#command-cost), then its Folder reach; class short while it cannot be given
-- now.
function battle_cursor.draw_name(document)
  local shown = focused_name(document)
  local problem, reach = shown.problem, shown.reach
  -- A text strip already names the focused button; icons and keys need the name beside them.
  local strip = ui.layout("strip")
  local folder = battle_state.folder.active
  local named = strip ~= "text"
  lookup(document, "command-label"):set_text(named and shown.name or "")
  draw_line(
    document,
    "command-cost",
    shown.cost > 0 and t("battle.mp_cost", { mp = shown.cost }) or ""
  )
  draw_line(document, "command-problem", problem)
  draw_line(document, "command-reach", reach)
  set_class(document, "command-name", "reach", reach ~= "")
  lookup(document, "fight"):set_class("reach", reach ~= "")
  set_class(document, "command-name", "short", shown.short or problem ~= "")
  set_class(document, "command-name", "problem", problem ~= "")
  local label = named and shown.name or ""
  local empty = label == "" and shown.cost == 0 and problem == "" and reach == ""
  set_class(document, "command-name", "empty", empty)
  set_class(document, "command-name", "on-button", named_on_button(document, shown))
  if battle_strip.cards() then
    place_bar_name(document)
  elseif folder and not named and not empty then
    place_name(document)
  else
    drop_name_place(document)
  end
end

-- Keeps the focus on the strip: the command the partner follows, else the first.
function battle_cursor.focus(document)
  local count = battle_state.command_count()
  if lookup(document, "open-bag"):has_focus() or strip_focused(document) then
    return
  end
  for index = 0, count - 1 do
    if battle_state.command(index).current then
      lookup(document, "command-" .. index):focus()
      return
    end
  end
  if count > 0 then
    lookup(document, "command-0"):focus()
  end
end

-- The grouped strip's walking order, as it shows; false when it has none or none of its buttons
-- holds the focus.
local function step_along_order(document, step)
  local order = battle_strip.order()
  for index, id in ipairs(order) do
    if lookup(document, id):has_focus() then
      lookup(document, order[(index - 1 + step) % #order + 1]):focus()
      return true
    end
  end
  return false
end

-- The icons with where each one's middle stands, and the focused one.
local function icon_middles(document)
  local icons, from = {}, nil
  for index = 0, battle_state.command_count() - 1 do
    if battle_state.command(index).icon ~= "" then
      local button = lookup(document, "command-" .. index)
      local left, _, width = button:rect()
      icons[#icons + 1] = { button = button, middle = left + width / 2 }
      if button:has_focus() then
        from = icons[#icons]
      end
    end
  end
  return icons, from
end

-- Left and right move along the strip's icons by where each one's middle stands on screen, so a
-- look whose tiles overlap (the pixel one) still reaches each of them; past the last icon the
-- default navigation goes on to the entries round the strip.
function battle_cursor.step(document, step)
  if step_along_order(document, step) then
    return true
  end
  local icons, from = icon_middles(document)
  if from == nil then
    return false
  end
  local best = nil
  for _, icon in ipairs(icons) do
    local ahead = (icon.middle - from.middle) * step
    if ahead > 0 and (best == nil or ahead < (best.middle - from.middle) * step) then
      best = icon
    end
  end
  if best == nil then
    return false
  end
  best.button:focus()
  return true
end
