-- The field menu's entries that come and go: Sleep, Praise and Scold greyed while they would be
-- refused, Carer (the poop cleanup's carer screen, care_achievements) while the cleanup is on and
-- the player has the poop kit, and Fish while a rod is held. In the original's grid they and
-- Calendar are the third row: Carer, Calendar, Fish (the panel's classes "has-carer" and
-- "has-fish" place them).

pause_entries = {}

function pause_entries.carer_shown()
  local state = carer.state()
  return state ~= nil and state.kit
end

function pause_entries.mark(document, original)
  local state = pause_state
  local fishing = state.fishing() ~= 0
  local carer_shown = pause_entries.carer_shown()
  document:get("sleep"):set_class("unavailable", not state.can_sleep())
  document:get("praise"):set_class("unavailable", not state.can_praise())
  document:get("scold"):set_class("unavailable", not state.can_praise())
  local panel = document:get("panel")
  panel:set_class("has-carer", original and carer_shown)
  panel:set_class("has-fish", original and fishing)
  panel:set_class("many-entries", not original and (carer_shown or fishing))
  document:get("sleep"):set_class("hidden", false)
  document:get("fish"):set_class("hidden", not fishing)
  document:get("fish"):set_class("unavailable", state.fishing() ~= 2)
  document:get("open-carer"):set_class("hidden", not carer_shown)
end

-- The third row's entries in the grid's order, after the six regular ones.
function pause_entries.third_row()
  local row = { "open-calendar" }
  if pause_entries.carer_shown() then
    table.insert(row, 1, "open-carer")
  end
  if pause_state.fishing() ~= 0 then
    row[#row + 1] = "fish"
  end
  return row
end

function pause_entries.open_carer()
  if pause_entries.carer_shown() then
    ui.show("care_achievements", true)
  end
end
