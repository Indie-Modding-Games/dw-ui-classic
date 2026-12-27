-- What the calendar shows, read from the settings calendar.* (dw-engine's
-- packages/content/packs/ui/contract/calendar.yaml): the days, their cups and the partner's entry.

cups = {}

cups.Unknown = "???"

-- The base cups' numbers: five classes with a letter, a sixth that is never held, and the special
-- ones, whose emblems stand in the sheets in the same order. The packs' cups share a trophy.
local Classes = { [0] = "D", "C", "B", "A", "S" }
local FirstEmblem = 6
local Trophy = 17
local Cloud = 18
local Stone = 20
-- The class whose cup some others ask for.
local ClassA = "main.tournament_names.0003"

local function number(name)
  return math.floor(tonumber(ui.setting("calendar." .. name)) or 0)
end

local function is(name)
  return ui.setting("calendar." .. name) == true
end

local function written(name)
  return ui.setting("calendar." .. name) or ""
end

-- The original's names are centred with spaces.
function cups.text(key)
  return key ~= "" and string.match(t(key), "^%s*(.-)%s*$") or ""
end

function cups.at(row)
  local prefix = "cup." .. row .. "."
  local state, index = written(prefix .. "state"), number(prefix .. "index")
  local known = state ~= "unknown"
  local letter = known and index >= 0 and Classes[index] or nil
  local shut = state == "closed"
  local emblem = index >= FirstEmblem and index - FirstEmblem or Trophy
  return {
    row = row,
    state = state,
    known = known,
    shut = shut,
    letter = letter,
    name = known and cups.text(written(prefix .. "name")) or cups.Unknown,
    emblem = not known and Cloud or emblem + (shut and Stone or 0),
    banner = written(prefix .. "banner"),
  }
end

-- What the chosen cup's card tells besides.
function cups.details(row)
  local prefix = "cup." .. row .. "."
  return {
    admits = is(prefix .. "admits"),
    rivals = number(prefix .. "rivals"),
    rivals_needed = number(prefix .. "rivals_needed"),
    recruits = number(prefix .. "recruits"),
    recruits_needed = number(prefix .. "recruits_needed"),
    class_a_needed = is(prefix .. "grade_a_needed"),
    class_a_won = is(prefix .. "grade_a_won"),
    class_a = cups.text(ClassA),
  }
end

local function rows_of(day)
  local rows = {}
  for row in string.gmatch(written("day." .. day .. ".cups"), "%d+") do
    rows[#rows + 1] = tonumber(row)
  end
  return rows
end

function cups.on(day)
  local held = {}
  for _, row in ipairs(rows_of(day)) do
    held[#held + 1] = cups.at(row)
  end
  return held
end

function cups.days()
  return math.max(1, number("days"))
end

function cups.days_of(row)
  local days = {}
  for day = 1, cups.days() do
    for _, held in ipairs(rows_of(day)) do
      if held == row then
        days[#days + 1] = day
      end
    end
  end
  return days
end

function cups.today()
  return math.floor(tonumber(ui.setting("hud.clock.day")) or 1)
end

-- The day `ahead` days after this one, in a year that starts again.
function cups.day_after(day, ahead)
  return (day - 1 + ahead) % cups.days() + 1
end

-- How many days are left until a day comes.
function cups.ahead(day)
  return (day - cups.today()) % cups.days()
end

function cups.when(ahead)
  if ahead == 0 then
    return t("collections.today")
  elseif ahead == 1 then
    return t("collections.tomorrow")
  end
  return t("calendar.in_days", { count = ahead })
end

function cups.arena_open()
  return is("arena_open")
end

function cups.partner()
  return cups.text(written("partner"))
end

-- The cup the partner is entered in and its day; nothing when there is none.
function cups.entry()
  local row = tonumber(ui.setting("calendar.signed")) or -1
  if row >= 0 then
    return cups.at(math.floor(row)), number("signed_day")
  end
end

local function hour(minutes)
  return t("hud.clock.time", {
    hour = string.format("%02d", minutes // 60),
    minute = string.format("%02d", minutes % 60),
  })
end

function cups.entries_time(day)
  return t("calendar.entries_time", {
    from = cups.day_after(day, -1),
    to = day,
    time = hour(number("sign_up_until")),
  })
end

function cups.enter_time()
  local from, to = number("sign_up_until"), number("enter_until")
  return t("calendar.enter_time", { from = hour(from), to = hour(to) })
end
