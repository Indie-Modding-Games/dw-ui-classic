-- What is moving on the card duel's table now: tracks that write one thing each while their time
-- runs, counted once per drawn frame. With none left on_tick does nothing.

timeline = {}

-- The most a drawn frame counts: a slow one is followed by many ticks that would eat a movement.
local LongestFrame = 0.1
local Speeds = { normal = 1, fast = 0.5 }

local tracks = {}
local frame, counted = 0, 0

-- The part of a tick that counts, so that a slow frame never jumps over a movement or a page.
function timeline.counted(seconds)
  if ui.frames() ~= frame then
    frame = ui.frames()
    counted = 0
  end
  local counts = math.min(seconds, LongestFrame - counted)
  counted = counted + counts
  return counts
end

function timeline.off()
  return ui.setting("card_motion") == "off" or ui.setting("reduced_motion") == true
end

-- How long a movement takes of its normal time.
function timeline.pace()
  return Speeds[ui.setting("card_motion")] or 1
end

local function drop(key)
  for place, track in ipairs(tracks) do
    if track.key == key then
      table.remove(tracks, place)
      return track
    end
  end
end

-- Adds a track: `step(seconds)` runs with 0 now, so a thing waits its turn where it will leave
-- from, and with the whole time at the end, before `done`. A track with the key of another takes
-- its place. One that `blocks` holds the page until it ends.
function timeline.add(track)
  local old = drop(track.key)
  if old and old.done then
    old.done()
  end
  track.pace = timeline.pace()
  track.at = track.at or 0
  track.time = 0
  tracks[#tracks + 1] = track
  track.step(0)
end

function timeline.stop(key)
  drop(key)
end

local function land(track)
  track.step(track.seconds)
  if track.done then
    track.done()
  end
end

function timeline.tick(seconds)
  if #tracks == 0 then
    return
  end
  local ended = {}
  for _, track in ipairs(tracks) do
    track.time = track.time + seconds / track.pace
    local at = track.time - track.at
    if at >= track.seconds then
      ended[#ended + 1] = track
    elseif at > 0 then
      track.step(at)
    end
  end
  for _, track in ipairs(ended) do
    if drop(track.key) then
      land(track)
    end
  end
end

-- Whether something that has to be seen is still moving.
function timeline.busy()
  for _, track in ipairs(tracks) do
    if track.blocks then
      return true
    end
  end
  return false
end

-- When the last of what has to be seen ends, from now.
function timeline.ends()
  local ends = 0
  for _, track in ipairs(tracks) do
    ends = track.blocks and math.max(ends, track.at + track.seconds - track.time) or ends
  end
  return ends
end

-- Everything lands at once; what `passes` goes with its moment.
function timeline.finish()
  while #tracks > 0 do
    local track = table.remove(tracks, 1)
    if not track.passes then
      land(track)
    end
  end
end
