-- The cursor of the developer menu's pages: the nearest control in the direction pressed, by where
-- each one is drawn, so a page only says which controls it has.

dev_cursor = {}

local vertical = { up = -1, down = 1 }
local sideways = { left = -1, right = 1 }

local function box(document, id)
  local left, top, width, height = document:get(id):rect()
  if width <= 0 or height <= 0 then
    return nil
  end
  return { left = left, top = top, right = left + width, bottom = top + height }
end

local function gap(from_low, from_high, to_low, to_high)
  return math.max(0, to_low - from_high, from_low - to_high)
end

function dev_cursor.focused(document, ids)
  for _, id in ipairs(ids) do
    if document:get(id):has_focus() then
      return id
    end
  end
  return nil
end

-- The control of `ids` next to `from`, or nil when there is none that way.
function dev_cursor.next(document, ids, from, action)
  local here = box(document, from)
  local step = vertical[action] or sideways[action]
  if here == nil or step == nil then
    return nil
  end
  local low, high, side_low, side_high = "left", "right", "top", "bottom"
  if vertical[action] ~= nil then
    low, high, side_low, side_high = "top", "bottom", "left", "right"
  end
  local best, best_cost
  for _, id in ipairs(ids) do
    local there = id ~= from and box(document, id) or nil
    if there ~= nil then
      local ahead = step > 0 and there[low] - here[high] or here[low] - there[high]
      if ahead > -4 then
        local aside = gap(here[side_low], here[side_high], there[side_low], there[side_high])
        local lean = math.abs(there[side_low] - here[side_low]) / 1000
        local cost = math.max(0, ahead) + aside * 3 + lean
        if best_cost == nil or cost < best_cost then
          best, best_cost = id, cost
        end
      end
    end
  end
  return best
end

function dev_cursor.take(document, id)
  document:get(id):focus()
end
