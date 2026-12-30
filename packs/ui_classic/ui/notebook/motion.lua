-- What moves once: the cover, a page that turns, a drawing that comes out, a note being written.
-- With reduced motion everything is at its end at once.

motion = {}

local running = {}
motion.still = false

local function ease(share)
  local left = 1 - share
  return 1 - left * left * left
end

-- Calls step(share) from 0 to 1 over `lasts` seconds after `waits`. A name runs once: a new one
-- ends the old. It does not start while held() is true.
function motion.run(name, waits, lasts, step, held)
  local before = running[name]
  if before ~= nil then
    running[name] = nil
    before.step(1)
  end
  if motion.still then
    step(1)
    return
  end
  step(0)
  running[name] = { waits = waits, lasts = lasts, step = step, held = held }
end

-- Takes everything to its end.
function motion.finish()
  local ending = running
  running = {}
  for _, one in pairs(ending) do
    one.step(1)
  end
end

function motion.tick(seconds)
  local over = {}
  for name, one in pairs(running) do
    if one.waits > 0 then
      one.waits = one.waits - seconds
    elseif one.at ~= nil or one.held == nil or not one.held() then
      one.at = (one.at or 0) + seconds
      if one.at >= one.lasts then
        over[#over + 1] = name
      else
        one.step(ease(one.at / one.lasts))
      end
    end
  end
  for _, name in ipairs(over) do
    local one = running[name]
    running[name] = nil
    one.step(1)
  end
end

function motion.busy()
  return next(running) ~= nil
end

function motion.fade(element, waits, lasts)
  motion.run(element.id .. "-fade", waits, lasts, function(share)
    if share >= 1 then
      element:remove_property("opacity")
    else
      element:set_property("opacity", string.format("%.3f", share))
    end
  end)
end

-- Comes from big to its size, as a stamp hits the paper.
function motion.hit(element, waits, turn)
  motion.run(element.id .. "-hit", waits, 0.22, function(share)
    if share >= 1 then
      element:remove_property("transform")
      element:remove_property("opacity")
    else
      element:set_property("opacity", share > 0 and "1" or "0")
      element:set_property(
        "transform",
        string.format("rotate(%ddeg) scale(%.3f)", turn, 2.2 - 1.2 * share)
      )
    end
  end)
end

-- One side of a leaf from an angle to another, in shadow the more it stands.
function motion.leaf(document, id, shade, waits, lasts, from, to)
  local leaf = document:get(id)
  motion.run(id, waits, lasts, function(share)
    local over = share >= 1
    leaf:set_class("moving", not over and (share > 0 or waits == 0))
    if not over then
      local angle = from + (to - from) * share
      leaf:set_property("transform", string.format("perspective(140rem) rotateY(%.2fdeg)", angle))
      if shade ~= nil then
        local dark = math.abs(angle) / 90 * 0.45
        document:get(shade):set_property("opacity", string.format("%.3f", dark))
      end
    end
  end)
end
