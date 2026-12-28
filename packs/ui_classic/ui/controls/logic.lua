-- The controls page (docs: architecture/controls.md, «Changing the controls»): each action with the
-- keys and the gamepad's buttons that do it, by groups. Picking a cell asks the game for the
-- action's new control (controls_capture); the game takes the next key or button, tells what
-- already has it (controls.taken) and keeps the player's choice.

local Rows = 13
local Groups = 8
local KeysPerCell = 4
local Columns = { "keyboard", "gamepad", "reset" }

local groups = {}
local page = 1
local cursor = { row = 1, column = 1, foot = nil }
local asking_all = false
-- The question on screen had its answer in focus already.
local asked = false

local function text(name)
  return ui.setting(name) or ""
end

local function read_groups()
  groups = {}
  for group, action in string.gmatch(text("controls.actions"), "(%S-)/(%S+)") do
    if #groups == 0 or groups[#groups].name ~= group then
      groups[#groups + 1] = { name = group, actions = {} }
    end
    local actions = groups[#groups].actions
    actions[#actions + 1] = action
  end
end

local function actions()
  return groups[page] ~= nil and groups[page].actions or {}
end

-- What each text and cell shows, so only what changed is laid out again.
local written = {}

local function unchanged(id, value)
  local same = written[id] == value
  written[id] = value
  return same
end

-- A text of one line, squeezed into its box when a language is too long for it.
local function write(document, room, label, value)
  if unchanged(label, value) then
    return
  end
  local element = document:get(label)
  element:set_text(value)
  fit_text.fit(document:get(room), { element })
end

-- Keys are drawn down to this part of their width; past it the last ones become a count.
local Narrowest = 0.8
local crowded = {}

local function room_of(cell)
  local _, _, width = cell.room:rect()
  return width
end

-- A box keeps its old size until the document is laid out again, some ticks after a change. The
-- probe takes a new width with each change, so once it measures that, so does the rest.
local probe = { width = 1 }

local function lay_out_again(document)
  probe.width = probe.width % 8 + 1
  document:get("layout-probe"):set_property("width", probe.width .. "dp")
end

local function laid_out(document)
  local _, _, width = document:get("layout-probe"):rect()
  return math.abs(width - probe.width) < 0.5
end

-- One key less while they do not fit; true when it took one out.
local function thin_out(cell)
  local left = cell.keys[1]:rect()
  local x, _, width = cell.keys[#cell.keys]:rect()
  if #cell.keys == 1 or (x + width - left) * Narrowest <= room_of(cell) then
    return false
  end
  -- A hidden key keeps its last box, so it is no longer measured.
  table.remove(cell.keys):set_class("hidden", true)
  cell.more:set_text("+" .. cell.count - #cell.keys)
  cell.ready = false
  return true
end

local function thin_cells(document)
  if not laid_out(document) then
    return
  end
  local changed = false
  for _, cell in pairs(crowded) do
    if thin_out(cell) then
      changed = true
    elseif not cell.ready then
      cell.ready = true
      cell.fit()
    end
  end
  if changed then
    lay_out_again(document)
  end
end

local function draw_keys(document, prefix, row, controls)
  local id = prefix .. "-" .. row
  if unchanged(id, controls) then
    return
  end
  local keys = {}
  local count = 0
  for control in string.gmatch(controls, "%S+") do
    count = count + 1
    if count <= KeysPerCell then
      keys[count] = document:get(id .. "-" .. count)
      keys[count]:set_prompt("control:" .. control)
    end
  end
  for index = 1, KeysPerCell do
    document:get(id .. "-" .. index):set_class("hidden", index > #keys)
    document:get(id .. "-" .. index):set_class("spare", index > 1)
  end
  local more = document:get(prefix .. "-more-" .. row)
  more:set_text(count > #keys and "+" .. count - #keys or "")
  local cell = { keys = keys, count = count, more = more }
  cell.room = document:get(prefix .. "-room-" .. row)
  crowded[id] = #keys > 0 and cell or nil
  cell.fit = function()
    local parts = table.move(keys, 1, #keys, 1, {})
    -- The count's box is as old as its text: an empty one is not measured either.
    parts[#parts + 1] = #keys < count and more or nil
    fit_text.fit(document:get(prefix .. "-caps-" .. row), parts, function()
      return cell.ready and room_of(cell) or 0
    end)
  end
  cell.fit()
  lay_out_again(document)
end

local function waits(action, column)
  return text("controls.capture") == action and text("controls.capture_side") == column
end

-- A hidden row has no width to fit into, so its texts are measured again when it is next shown.
local function forget_row(row)
  for _, id in ipairs({ "name-", "kb-", "pad-", "reset-text-" }) do
    written[id .. row] = nil
  end
end

local function draw_rows(document)
  local list = actions()
  for row = 1, Rows do
    local action = list[row]
    document:get("row-" .. row):set_class("hidden", action == nil)
    if action == nil then
      forget_row(row)
    else
      write(document, "reset-room-" .. row, "reset-text-" .. row, t("touch_layout.reset"))
      write(document, "name-room-" .. row, "name-" .. row, action_labels.name(action))
      draw_keys(document, "kb", row, text("controls.keyboard." .. action))
      draw_keys(document, "pad", row, text("controls.gamepad." .. action))
      local changed = ui.setting("controls.changed." .. action) == true
      document:get("row-" .. row):set_class("changed", changed)
      document:get("reset-" .. row):set_class("away", not changed)
      for _, column in ipairs({ "keyboard", "gamepad" }) do
        document:get(column .. "-" .. row):set_class("waiting", waits(action, column))
      end
    end
  end
end

local function draw_groups(document)
  for index = 1, Groups do
    local button = document:get("group-" .. index)
    button:set_class("hidden", groups[index] == nil)
    button:set_class("on", index == page)
    if groups[index] ~= nil then
      local name = action_labels.group(groups[index].name)
      write(document, "group-room-" .. index, "group-text-" .. index, name)
    end
  end
end

local function taken()
  return text("controls.taken") ~= ""
end

local function can_swap()
  return ui.setting("controls.can_swap") == true
end

local function control_label(control)
  return ui.prompt("control:" .. control)
end

local function message()
  if asking_all then
    return t("controls.ask_all")
  end
  local action = text("controls.capture")
  if action ~= "" then
    local pad = text("controls.capture_side") == "gamepad"
    return t(pad and "controls.press_button" or "controls.press_key", {
      action = action_labels.name(action),
      cancel = t("prompt.key.escape"),
      seconds = string.format("%d", ui.setting("controls.capture_seconds") or 0),
    })
  end
  if taken() then
    local by = text("controls.taken_by")
    local key = by == "" and "kept" or (can_swap() and "taken" or "stuck")
    return t("controls." .. key, {
      control = control_label(text("controls.taken")),
      actions = action_labels.list(by),
    })
  end
  return t("controls.intro")
end

-- The notice's question: every control back, or the exchange of a control something else has.
local function question()
  return asking_all or (taken() and can_swap())
end

local heights = {}

local function message_height(room)
  if heights[1] == nil then
    heights[1] = function()
      local _, _, _, height = room:rect()
      return height
    end
  end
  return heights[1]
end

local function draw_notice(document)
  local notice = document:get("notice")
  notice:set_class("waiting", text("controls.capture") ~= "")
  notice:set_class("taken", taken())
  local room = document:get("message-room")
  fit_text.wrap(document:get("message"), message(), message_height(room))
  document:get("answers"):set_class("hidden", not question())
  document:get("answer-yes"):set_text(t(asking_all and "touch_layout.reset" or "controls.swap"))
  document:get("answer-no"):set_text(t("controls.leave"))
  document:get("reset-all"):set_class("away", ui.setting("controls.any_changed") ~= true)
end

local function draw_captions(document)
  for _, side in ipairs({ "keyboard", "gamepad" }) do
    write(document, side .. "-room", side .. "-text", t("controls." .. side))
  end
end

local function draw(document)
  draw_captions(document)
  draw_groups(document)
  draw_rows(document)
  draw_notice(document)
end

local function focus_cell(document)
  if cursor.foot ~= nil then
    local reset_all = cursor.foot == 1 and not document:get("reset-all"):has_class("away")
    document:get(reset_all and "reset-all" or "back"):focus()
    return
  end
  cursor.row = math.max(1, math.min(#actions(), cursor.row))
  local reset_away = document:get("reset-" .. cursor.row):has_class("away")
  if cursor.column == 3 and reset_away then
    cursor.column = 2
  end
  document:get(Columns[cursor.column] .. "-" .. cursor.row):focus()
end

local function prompts(document)
  document:get("prompt-confirm"):set_prompt("confirm")
  document:get("prompt-cancel"):set_prompt("cancel")
  document:get("prompt-group-previous"):set_prompt("tab_previous")
  document:get("prompt-group-next"):set_prompt("tab_next")
end

-- A notice about the last control pressed goes away as the player moves on.
local function drop_notice()
  if taken() then
    ui.send(commands.ControlsCaptureCancel)
  end
end

function cell_focus(_document, row, column)
  cursor.row, cursor.column, cursor.foot = tonumber(row), tonumber(column), nil
end

function foot_focus(index)
  cursor.foot = tonumber(index)
end

function show_group(document, index)
  if question() or groups[tonumber(index)] == nil then
    return
  end
  drop_notice()
  page = tonumber(index)
  cursor.row, cursor.column, cursor.foot = 1, math.min(cursor.column, 2), nil
  draw(document)
  focus_cell(document)
end

function change(row, column)
  local action = actions()[tonumber(row)]
  if action ~= nil and not question() then
    ui.send(commands.ControlsCapture, column .. "/" .. action)
  end
end

function reset(row)
  local action = actions()[tonumber(row)]
  if action ~= nil and not question() then
    ui.send(commands.ControlsReset, action)
  end
end

function ask_reset_all(document)
  if ui.setting("controls.any_changed") == true and not question() then
    asking_all, asked = true, true
    draw_notice(document)
    document:get("answer-no"):focus()
  end
end

function answer(document, yes)
  if asking_all then
    asking_all = false
    if yes then
      ui.send(commands.ControlsResetAll)
    end
  else
    ui.send(yes and commands.ControlsSwap or commands.ControlsCaptureCancel)
  end
  draw_notice(document)
  focus_cell(document)
end

function back()
  if not question() then
    ui.send(commands.ControlsDone)
  end
end

local function step_answers(document, action)
  if action == "left" or action == "right" then
    local yes = document:get("answer-yes")
    document:get(yes:has_focus() and "answer-no" or "answer-yes"):focus()
  elseif action == "cancel" or action == "menu" then
    answer(document, false)
  else
    return action ~= "confirm"
  end
  return true
end

local function step_foot(document, action)
  if action == "left" or action == "right" then
    cursor.foot = cursor.foot == 1 and 2 or 1
  elseif action == "up" then
    cursor.foot, cursor.row = nil, #actions()
  else
    cursor.foot, cursor.row = nil, 1
  end
  focus_cell(document)
end

local function step_cell(document, action)
  if action == "left" then
    cursor.column = math.max(1, cursor.column - 1)
  elseif action == "right" then
    cursor.column = math.min(3, cursor.column + 1)
  elseif action == "up" and cursor.row > 1 then
    cursor.row = cursor.row - 1
  elseif action == "down" and cursor.row < #actions() then
    cursor.row = cursor.row + 1
  else
    cursor.foot = 2
  end
  focus_cell(document)
end

local Steps = { up = true, down = true, left = true, right = true }

function on_action(document, action)
  if question() then
    return step_answers(document, action)
  end
  if action == "cancel" or action == "menu" then
    back()
    return true
  end
  if action == "tab_previous" or action == "tab_next" then
    local step = action == "tab_next" and 1 or -1
    show_group(document, (page - 1 + step) % #groups + 1)
    return true
  end
  if Steps[action] then
    drop_notice()
    if cursor.foot ~= nil then
      step_foot(document, action)
    else
      step_cell(document, action)
    end
    return true
  end
  return false
end

function on_show(document)
  written = {}
  asking_all, asked = false, false
  page = 1
  cursor.row, cursor.column, cursor.foot = 1, ui.device() == "gamepad" and 2 or 1, nil
  read_groups()
  draw(document)
  prompts(document)
  focus_cell(document)
end

function on_setting(document, name)
  if string.sub(name, 1, 9) ~= "controls." then
    return
  end
  draw_rows(document)
  draw_notice(document)
  if not question() then
    asked = false
    focus_cell(document)
  elseif not asked then
    asked = true
    document:get("answer-yes"):focus()
  end
end

function on_tick(document)
  thin_cells(document)
  fit_text.tick()
end

function on_language(document)
  written = {}
  draw(document)
end

function on_device(document)
  written = {}
  draw(document)
  prompts(document)
end
