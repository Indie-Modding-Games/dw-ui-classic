-- The field menu's entries that come and go: Sleep, Praise and Scold greyed while they would be
-- refused, Carer (the poop cleanup's carer screen, care_achievements) while the cleanup is on and
-- the player has the poop kit, Notebook once it was handed over, and Fish while a rod is held. In
-- the original's grid they and Calendar are the third row: Carer, Calendar, Notebook, Fish (the
-- classes "third-of-<count>" and "third-at-<place>" place them).

pause_entries = {}

local ThirdRow = { "open-carer", "open-calendar", "open-notebook", "fish" }

function pause_entries.carer_shown()
  local state = carer.state()
  return state ~= nil and state.kit
end

local function notebook_owned()
  return ui.setting("notebook.owned") == true
end

local function place(document, row)
  for at, id in ipairs(row) do
    local element = document:get(id)
    for count = 1, #ThirdRow do
      element:set_class("third-of-" .. count, count == #row)
      element:set_class("third-at-" .. count, count == at)
    end
  end
end

function pause_entries.mark(document, original)
  local state = pause_state
  local fishing = state.fishing() ~= 0
  local carer_shown = pause_entries.carer_shown()
  document:get("sleep"):set_class("unavailable", not state.can_sleep())
  document:get("praise"):set_class("unavailable", not state.can_praise())
  document:get("scold"):set_class("unavailable", not state.can_praise())
  local panel = document:get("panel")
  local row = pause_entries.third_row()
  panel:set_class("many-entries", not original and #row > 1)
  place(document, row)
  document:get("sleep"):set_class("hidden", false)
  document:get("fish"):set_class("hidden", not fishing)
  document:get("fish"):set_class("unavailable", state.fishing() ~= 2)
  document:get("open-carer"):set_class("hidden", not carer_shown)
  document:get("open-notebook"):set_class("hidden", not notebook_owned())
end

-- The third row's entries in the grid's order, after the six regular ones.
function pause_entries.third_row()
  local row = { "open-calendar" }
  if pause_entries.carer_shown() then
    table.insert(row, 1, "open-carer")
  end
  if notebook_owned() then
    row[#row + 1] = "open-notebook"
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
