-- Where a thing of the table is drawn, away from the place its sheet gives it: x and y in dp,
-- its angle, scale, turn (180 shows a card's back) and opacity. The board itself never moves, so
-- clearing a pose shows the truth.

pose = {}

local Rest = { x = 0, y = 0, angle = 0, scale = 1, turn = 0, opacity = 1 }
local Fields = { "x", "y", "angle", "scale", "turn", "opacity" }
local held = {}
local leans = {}

local function filled(values, base)
  local full = {}
  for _, field in ipairs(Fields) do
    full[field] = values[field] or base[field]
  end
  return full
end

local function transform_of(id, at)
  local parts = { string.format("translate(%.2fdp, %.2fdp)", at.x, at.y) }
  local angle = at.angle + (leans[id] or 0)
  if angle ~= 0 then
    parts[#parts + 1] = string.format("rotate(%.2fdeg)", angle)
  end
  -- A turn is flat: the renderer cuts what leaves the table's plane, half of a card in space.
  if at.turn ~= 0 then
    local width = math.max(0.02, math.abs(math.cos(math.rad(at.turn))))
    parts[#parts + 1] = string.format("scaleX(%.4f)", width)
  end
  if at.scale ~= 1 then
    parts[#parts + 1] = string.format("scale(%.4f)", at.scale)
  end
  return table.concat(parts, " ")
end

function pose.now(id)
  return held[id] or Rest
end

function pose.put(document, id, values)
  local at = filled(values, Rest)
  local element = document:get(id)
  -- `ease.settle` goes past its end, and an opacity over 1 is drawn as almost none.
  at.opacity = math.max(0, math.min(1, at.opacity))
  held[id] = at
  element:set_property("transform", transform_of(id, at))
  element:set_property("opacity", string.format("%.3f", at.opacity))
  element:set_class("face-away", at.turn > 90)
end

function pose.clear(document, id)
  if held[id] == nil then
    return
  end
  local element = document:get(id)
  held[id] = nil
  pose.lean(document, id, leans[id])
  element:remove_property("opacity")
  element:set_class("face-away", false)
end

-- The angle a thing lies at when nothing moves it, over which its poses go.
function pose.lean(document, id, angle)
  leans[id] = angle ~= 0 and angle or nil
  if held[id] then
    pose.put(document, id, held[id])
  elseif leans[id] then
    document:get(id):set_property("transform", string.format("rotate(%.1fdeg)", angle))
  else
    document:get(id):remove_property("transform")
  end
end

local function between(from, to, k)
  local at = {}
  for _, field in ipairs(Fields) do
    at[field] = from[field] + (to[field] - from[field]) * k
  end
  return at
end

-- A card in flight turns in the middle of its way, so both of its sides are seen.
local TurnFrom, TurnFor = 0.28, 0.4

local function turned(share)
  return ease.sway(math.max(0, math.min(1, (share - TurnFrom) / TurnFor)))
end

-- Moves a thing along `steps`, each with its `seconds`, its `ease`, the fields it changes, and how
-- high its way curves (`arc`, which makes it a flight). `how`: `from` (else where it is), `at`,
-- `blocks`, `keep` (stays there at the end; else it goes back to its own place) and `done`.
function pose.walk(document, id, how, steps)
  local start = filled(how.from or pose.now(id), Rest)
  local legs, total, last = {}, 0, start
  for _, step in ipairs(steps) do
    local goal = filled(step, last)
    legs[#legs + 1] = { begins = total, step = step, from = last, to = goal }
    total = total + step.seconds
    last = goal
  end
  timeline.add({
    key = id,
    at = how.at,
    seconds = total,
    blocks = how.blocks,
    step = function(time)
      local leg = legs[1]
      for _, one in ipairs(legs) do
        leg = time >= one.begins and one or leg
      end
      local share = math.min(1, (time - leg.begins) / leg.step.seconds)
      local at = between(leg.from, leg.to, (leg.step.ease or ease.both)(share))
      if leg.step.arc then
        at.y = at.y - leg.step.arc * 4 * share * (1 - share)
        at.turn = leg.from.turn + (leg.to.turn - leg.from.turn) * turned(share)
      end
      pose.put(document, id, at)
    end,
    done = function()
      if not how.keep then
        pose.clear(document, id)
      end
      if how.done then
        how.done()
      end
    end,
  })
end

-- A thing that appears: it comes from a little lower (or `from`) as it fades in.
function pose.enter(document, id, seconds, from, at)
  pose.walk(
    document,
    id,
    { from = from or { y = 8, opacity = 0 }, at = at },
    { { seconds = seconds, ease = ease.out, x = 0, y = 0, scale = 1, opacity = 1 } }
  )
end
