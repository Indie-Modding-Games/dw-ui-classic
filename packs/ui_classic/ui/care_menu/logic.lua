-- The care menu (care_menu, an improvement; apps/docs/guides/quality-of-life.md): the partner's
-- needs now as the game ranks them (partner.care), the most urgent first. Confirm on a row that an
-- item answers opens the bag on those items; on the toilet with a portable one in the bag, spends
-- it; on a scold that would count, plays the field's scold; on the others it only explains. The
-- game closes the menu for the scene it plays; an answer without one shows under the rows. Cancel
-- or the menu key closes it.

local RowCount = 9

local function rows()
  return partner.care().rows
end

local function help_of(row)
  if row.slot ~= nil then
    return t("care_menu.help.toilet_item", { item = t(row.item), count = row.item_count })
  end
  return t("care_menu.help." .. row.need)
end

local function idle(row)
  return row.filter == "" and row.slot == nil and row.need ~= "scold"
end

local function draw_answer(document)
  local answer = bag.result()
  local element = document:get("answer")
  element:set_class("hidden", answer == nil)
  if answer ~= nil then
    element:set_text(t(answer.key, { name = answer.item ~= "" and t(answer.item) or "" }))
  end
end

local function draw(document)
  local list = rows()
  for index = 0, RowCount - 1 do
    local row = list[index + 1]
    local element = document:get("row-" .. index)
    element:set_class("hidden", row == nil)
    if row ~= nil then
      element:set_class("urgent", row.urgent)
      element:set_class("idle", idle(row))
      document:get("row-" .. index .. "-need"):set_text(t("care_menu.need." .. row.need))
      document:get("row-" .. index .. "-mark"):set_text(row.urgent and t("care_menu.urgent") or "")
      document:get("row-" .. index .. "-help"):set_text(help_of(row))
    end
  end
  document:get("empty"):set_class("hidden", #list > 0)
  draw_answer(document)
  document:get("prompt-confirm"):set_prompt("confirm")
  document:get("prompt-cancel"):set_prompt("cancel")
end

local function focus_first(document)
  if #rows() > 0 then
    document:get("row-0"):focus()
  end
end

function act(index)
  local row = rows()[index + 1]
  if row == nil then
    return
  end
  if row.filter ~= "" then
    ui.hide(document_name)
    ui.send(commands.OpenPartnerMenu, "shortcut:items:" .. row.filter)
  elseif row.slot ~= nil then
    ui.send(commands.BagUse, row.slot)
  elseif row.need == "scold" then
    ui.hide(document_name)
    ui.send(commands.Scold)
  end
end

function on_show(document)
  draw(document)
  focus_first(document)
end

function on_setting(document, name)
  if name == "hud.revision" then
    draw(document)
  elseif name == "bag.result" or name == "bag.result_item" then
    draw_answer(document)
  end
end

function on_language(document)
  draw(document)
end

function on_device(document)
  draw(document)
end

function on_action(_document, action)
  if action == "cancel" or action == "menu" then
    ui.hide(document_name)
    return true
  end
  return false
end
