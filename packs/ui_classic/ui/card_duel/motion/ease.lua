-- How a movement gains and loses speed: each takes the share of its time and gives the share of
-- its way. `settle` goes a little past the end and comes back, like a card that is put down.

ease = {}

local SettlePast = 0.9

function ease.out(k)
  return 1 - (1 - k) ^ 3
end

function ease.into(k)
  return k ^ 3
end

function ease.both(k)
  return k < 0.5 and 4 * k ^ 3 or 1 - (2 - 2 * k) ^ 3 / 2
end

-- A long way over the table: it sets off at once and lands slowly.
function ease.glide(k)
  local share = k ^ 0.85
  return share * share * (3 - 2 * share)
end

function ease.sway(k)
  return (1 - math.cos(math.pi * k)) / 2
end

function ease.settle(k)
  return 1 + (SettlePast + 1) * (k - 1) ^ 3 + SettlePast * (k - 1) ^ 2
end
