-- What the notebook tells of its open goal, read from the game's settings.

notebook = {}

notebook.Slots = 6
notebook.Notes = 3
notebook.Needs = 2
notebook.Done = 4

local function number(name)
  return math.floor(tonumber(ui.setting("notebook." .. name)) or 0)
end

local function text(name)
  return ui.setting("notebook." .. name) or ""
end

-- A text the game names by its key; nothing until the player knows it.
local function told(name)
  local key = text(name)
  return key ~= "" and t(key) or nil
end

local function read_entry(at)
  local from = "entry." .. at .. "."
  local entry = {
    id = text(from .. "id"),
    level = number(from .. "level"),
    seen = number(from .. "seen"),
    name = told(from .. "name"),
    place = told(from .. "place"),
    drawing = text(from .. "drawing"),
    x = tonumber(ui.setting("notebook." .. from .. "x")) or 0,
    y = tonumber(ui.setting("notebook." .. from .. "y")) or 0,
    notes = {},
  }
  for note = 1, notebook.Notes do
    entry.notes[note] = told(from .. "note." .. note)
  end
  return entry
end

-- Reads everything again.
function notebook.read()
  notebook.goal = number("goal")
  notebook.goals = number("goals")
  notebook.title = told("goal.title") or ""
  notebook.stamp = told("goal.stamp") or ""
  notebook.picture = text("goal.picture")
  notebook.map = text("map")
  notebook.ask = told("ask") or ""
  notebook.hints = ui.setting("notebook_hints") ~= false
  notebook.done = number("done")
  notebook.finished = ui.setting("notebook.goal.finished") == true
  notebook.entries = {}
  for at = 1, math.min(number("entries"), notebook.Slots) do
    notebook.entries[at] = read_entry(at)
  end
  notebook.tallies = {}
  for at = 1, number("tallies") do
    local from = "tally." .. at .. "."
    notebook.tallies[at] = {
      label = told(from .. "label"),
      count = number(from .. "count"),
      goal = number(from .. "goal"),
    }
  end
end

-- How far the goal is, in words and from 0 to 1, and what it asks for besides: each a yes or a no.
function notebook.progress()
  local all = #notebook.entries
  local parts = { t("notebook.progress", { done = notebook.done, all = all }) }
  local share, needs = nil, {}
  for _, tally in ipairs(notebook.tallies) do
    if tally.goal == 1 then
      needs[#needs + 1] = { label = tally.label or "", met = tally.count >= 1 }
    else
      local count = t("notebook.count", { count = tally.count, goal = tally.goal })
      parts[#parts + 1] = (tally.label or "") .. " " .. count
      share = share or math.min(1, tally.count / tally.goal)
    end
  end
  if notebook.finished then
    return t("notebook.finished"), 1, needs
  end
  return table.concat(parts, " · "), share or (all > 0 and notebook.done / all or 0), needs
end

-- The name to show, which the player learns with the last hint.
function notebook.name_of(entry)
  return entry.name or t(entry.level > 0 and "notebook.unknown_name" or "notebook.unknown")
end
