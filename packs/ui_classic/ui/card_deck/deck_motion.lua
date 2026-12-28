-- How the deck builder's cards move: one that joins the deck flies from the cards owned to its
-- stack and one that leaves flies back, the other stacks make room, and pages, decks and windows
-- come in. The screen has already drawn what is true; this only plays the way there, so nothing
-- waits for it. The movements' tools are the duel table's (../card_duel/motion).

deck_motion = {}

local Copies = 4
local Shown, Stacks, Pairs = 10, 30, 3
local CardShape = 1.36
-- Where each group of places starts on the stage, a window's frame included.
local Corners = {
  owned = { 12, 98 },
  stack = { 710, 16 },
  chosen = { 32, 513 },
}
local Flight = { seconds = 0.36, apart = 0.07, arc = 26 }
local Glide, Page, Row = 0.24, 0.2, 0.018
local Chosen, Window = 0.16, 0.16

local last = nil
local clock = 0
local lands = {}
local flying = {}

local function spot_of(group, id)
  local place, corner = board.place(id), Corners[group]
  return {
    id = id,
    width = place.width,
    x = corner[1] + place.left + place.width / 2,
    y = corner[2] + place.top + place.width * CardShape / 2,
  }
end

local function read()
  local now = {
    deck = board.number("deck.cursor"),
    decks = board.number("deck.count"),
    first = board.number("cards.first"),
    owned = {},
    list = {},
    stacks = {},
    picked = board.flag("picked") and board.number("picked.id") or -1,
    dialog = board.text("dialog"),
    note = board.text("note"),
    cursor = table.concat({
      board.text("area"),
      board.number("cards.cursor"),
      board.number("stack.cursor"),
      board.number("filter.cursor"),
      board.number("dialog.cursor"),
    }, " "),
  }
  for slot = 0, math.min(board.number("cards.shown"), Shown) - 1 do
    local card = board.number("card." .. slot .. ".id")
    now.owned[card] = spot_of("owned", "owned-" .. slot)
    now.list[slot + 1] = card
  end
  for stack = 0, math.min(board.number("stack.count"), Stacks) - 1 do
    local spot = spot_of("stack", "stack-" .. stack)
    spot.copies = board.number("stack." .. stack .. ".copies")
    spot.face = card_face.read("card_deck.stack." .. stack)
    now.stacks[board.number("stack." .. stack .. ".id")] = spot
  end
  return now
end

local function give_back(document, copy)
  local id = "flight-" .. copy
  flying[copy] = nil
  pose.clear(document, id)
  document:get(id):set_class("none", true)
end

-- A copy of the card flies from one spot to another. `to` says where at each moment, for the
-- stacks may make room meanwhile.
local function fly(document, face, from, to, at, leaves)
  local copy = 0
  while flying[copy] do
    copy = copy + 1
  end
  if copy >= Copies or face == nil then
    return false
  end
  local id = "flight-" .. copy
  flying[copy] = true
  local card = card_face.show(document, id, face)
  card:set_property("font-size", string.format("%.2fdp", from.width / 10))
  timeline.add({
    key = id,
    at = at,
    seconds = Flight.seconds,
    step = function(time)
      local share = time / Flight.seconds
      local k, goal = ease.glide(share), to()
      pose.put(document, id, {
        x = from.x + (goal.x - from.x) * k,
        y = from.y + (goal.y - from.y) * k - Flight.arc * 4 * share * (1 - share),
        scale = 1 + (goal.width / from.width - 1) * k,
        opacity = leaves and math.min(1, (1 - share) * 4) or 1,
      })
    end,
    done = function()
      give_back(document, copy)
    end,
  })
  return true
end

-- Where a card is when it is not in the deck: with the cards owned, or else the chosen one.
local function outside(now, card)
  if now.owned[card] then
    return now.owned[card]
  elseif now.picked == card then
    return spot_of("chosen", "chosen")
  end
end

local function changes(old, now)
  local gained, lost, copies = {}, {}, 0
  for card, spot in pairs(now.stacks) do
    local before = old.stacks[card] and old.stacks[card].copies or 0
    if spot.copies > before then
      gained[#gained + 1] = card
      copies = copies + spot.copies - before
    end
  end
  for card, spot in pairs(old.stacks) do
    local after = now.stacks[card] and now.stacks[card].copies or 0
    if spot.copies > after then
      lost[#lost + 1] = card
      copies = copies + spot.copies - after
    end
  end
  table.sort(gained)
  table.sort(lost)
  return gained, lost, copies
end

-- A stack whose first copy is still in the air stays out of sight until it lands.
local function hold(document, id, seconds)
  timeline.add({
    key = id,
    seconds = seconds,
    step = function()
      pose.put(document, id, { opacity = 0 })
    end,
    done = function()
      pose.walk(
        document,
        id,
        { from = { scale = 1.05 } },
        { { seconds = 0.12, ease = ease.out, scale = 1 } }
      )
    end,
  })
end

-- The stacks go from where they were drawn to their new places.
local function make_room(document, old, now, held)
  for card, spot in pairs(now.stacks) do
    local before = old.stacks[card]
    local left = (lands[card] or 0) - clock
    if left > 0 then
      hold(document, spot.id, left)
    elseif before then
      local was = held[before.id]
      local x, y = before.x + was.x - spot.x, before.y + was.y - spot.y
      if math.abs(x) + math.abs(y) > 0.5 then
        local from = { x = x, y = y, scale = before.width / spot.width * was.scale }
        pose.walk(
          document,
          spot.id,
          { from = from },
          { { seconds = Glide, ease = ease.out, x = 0, y = 0, scale = 1 } }
        )
      end
    else
      pose.enter(document, spot.id, Glide)
    end
  end
end

local function trade(document, old, now, gained, lost)
  local at = 0
  for _, card in ipairs(gained) do
    local from = outside(now, card)
    local stack = now.stacks[card]
    local face = card_face.read("card_deck." .. stack.id:gsub("%-", "."))
    local function to()
      return last.stacks[card] or stack
    end
    if from and fly(document, face, from, to, at) then
      if old.stacks[card] == nil then
        lands[card] = clock + at + Flight.seconds
      end
      card_sounds.play("slide", at)
      card_sounds.play("place", at + Flight.seconds - 0.05)
      at = at + Flight.apart
    end
  end
  for _, card in ipairs(lost) do
    local from = old.stacks[card]
    local home = outside(now, card) or { x = from.x - 90, y = from.y, width = from.width }
    local function to()
      return home
    end
    if fly(document, from.face, from, to, at, true) then
      card_sounds.play("slide", at)
      at = at + Flight.apart
    end
  end
end

-- What the stacks were drawn with, for they start from there; then none of them moves.
local function halt(document)
  local held = {}
  for stack = 0, Stacks - 1 do
    local id = "stack-" .. stack
    held[id] = pose.now(id)
    timeline.stop(id)
    pose.clear(document, id)
  end
  return held
end

local function deal(document, count, name, from)
  for place = 0, count - 1 do
    pose.enter(document, name .. place, Page, from, place * Row)
  end
end

local function deal_deck(document)
  lands = {}
  deal(document, math.min(board.number("stack.count"), Stacks), "stack-", { y = -10, opacity = 0 })
  card_sounds.play("shuffle")
end

local function same_list(old, now)
  return table.concat(old.list, " ") == table.concat(now.list, " ")
end

local function show_owned(document, old, now)
  if same_list(old, now) then
    return
  end
  local side = now.first == old.first and 0 or now.first > old.first and 22 or -22
  deal(document, #now.list, "owned-", { x = 0, y = side == 0 and 8 or side, opacity = 0 })
  card_sounds.play("slide")
end

local function show_picked(document, old, now)
  if now.picked == old.picked or now.picked < 0 then
    return
  end
  pose.enter(document, "chosen", Chosen, { x = -8, opacity = 0.4 })
  for slot = 0, math.min(board.number("pair.count"), Pairs) - 1 do
    pose.enter(document, "pair-" .. slot, Chosen, { x = 8, opacity = 0.4 }, slot * 0.03)
  end
end

-- A window, or the veil behind it, comes in or is seen until it has faded.
local function show_window(document, id, opens, from)
  local element = document:get(id)
  if opens then
    from.opacity = 0
    pose.enter(document, id, Window, from)
  else
    pose.walk(document, id, {
      done = function()
        element:set_class("hidden", true)
      end,
    }, { { seconds = Window, ease = ease.both, opacity = 0 } })
  end
  element:set_class("hidden", false)
  element:set_class("leaving", not opens)
end

local function show_windows(document, old, now)
  if now.dialog ~= old.dialog then
    local opens = now.dialog ~= "none" and now.dialog ~= ""
    for _, id in ipairs({ "veil", "dialog" }) do
      show_window(document, id, opens, id == "veil" and {} or { y = 12, scale = 0.97 })
    end
    card_sounds.play(opens and "look_open" or "look_close")
  end
  if now.note ~= old.note and now.note ~= "" then
    pose.enter(document, "note", Window, { y = 10, opacity = 0 })
  end
end

local function land(document)
  timeline.finish()
  for copy = 0, Copies - 1 do
    if flying[copy] then
      give_back(document, copy)
    end
  end
  lands = {}
end

-- The builder opens: its cards are dealt.
function deck_motion.open(document)
  land(document)
  last = read()
  if timeline.off() then
    return
  end
  card_sounds.open()
  deal(document, #last.list, "owned-", { y = 14, opacity = 0 })
  deal_deck(document)
end

-- After each drawing: plays what is different from the one before.
function deck_motion.follow(document)
  if last == nil or timeline.off() then
    land(document)
    last = read()
    return
  end
  local old, now = last, read()
  local held = halt(document)
  last = now
  local gained, lost, copies = changes(old, now)
  if now.deck ~= old.deck or now.decks ~= old.decks or copies > Copies then
    deal_deck(document)
  else
    trade(document, old, now, gained, lost)
    make_room(document, old, now, held)
  end
  show_owned(document, old, now)
  show_picked(document, old, now)
  show_windows(document, old, now)
  if now.cursor ~= old.cursor and copies == 0 and same_list(old, now) then
    card_sounds.play("tick")
  end
end

-- A text written anew, in another language, is no movement.
function deck_motion.rest(document)
  land(document)
  last = read()
end

function deck_motion.tick(seconds)
  local counts = timeline.counted(seconds)
  clock = clock + counts / timeline.pace()
  timeline.tick(counts)
end
