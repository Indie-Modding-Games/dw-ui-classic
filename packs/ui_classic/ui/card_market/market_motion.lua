-- How the pack shop's things move: the pack that is torn, its cards that come out and turn, the SS
-- that comes to the middle, and the cards of each view. The screen has already drawn what is true
-- and the game keeps the opening's times; this plays the way from the drawing before. The
-- movements' tools are the duel table's (../card_duel/motion).

market_motion = {}

local CardShape = 1.36
-- Where the cards come out of the torn pack.
local MouthX, MouthY = 640, 330
local StripLean, BadgeLean = 24, 8
local BodyDrop = 49.3
local Out = { seconds = 0.44, apart = 0.09 }
local Turn = { seconds = 0.3, apart = 0.09 }
local Best = { seconds = 0.5, badge = 0.38 }
local Lay = { seconds = 0.34, apart = 0.06 }
local Row = { seconds = 0.22, most = 0.35 }
local Away = { seconds = 0.26, apart = 0.03, most = 0.12, drop = 46 }
local Fade = 0.16
local Gone = 0.24

local Panels = {
  buy = "view-buy",
  pack = "view-pack",
  odds = "view-odds",
  opened = "view-result",
  haul = "view-result",
  sell = "view-sell",
  album = "view-album",
  card = "view-card",
  complete = "view-complete",
}

-- The views without each part of the frame.
local Bare = {
  top = { opening = true, complete = true },
  money = { opening = true, complete = true },
  tabs = {
    pack = true,
    odds = true,
    opening = true,
    opened = true,
    haul = true,
    card = true,
    complete = true,
  },
}
-- The views that let the map be seen: a page fades out over it.
local Open = { opening = true, opened = true, haul = true }

local last = nil
local turning = {}

local function read()
  local view = widgets.text("view")
  local now = {
    view = view,
    stage = view == "opening" and widgets.text("open.stage") or "",
    pack = widgets.number("open.pack"),
    note = widgets.text("note"),
    count = cards.shown(),
    labels = cards.labels(),
    cursor = widgets.text("sell.focus") .. cards.cursor() .. " " .. widgets.number("pack.cursor"),
    spots = {},
    ids = {},
    up = {},
  }
  for slot = 0, cards.shown() - 1 do
    now.spots[slot] = cards.spot(slot)
    now.ids[slot + 1] = cards.is_drawn(slot) and cards.figure(slot, "card") or "-"
    now.up[slot] = now.stage == "backs" and cards.flag(slot, "marked")
  end
  now.list = table.concat(now.ids, " ")
  return now
end

local function middle(spot)
  return spot.left + spot.width / 2, spot.top + spot.width * CardShape / 2
end

-- The pose that draws a card's place at another point of the stage, as wide as `width`.
local function over(spot, x, y, width)
  local own_x, own_y = middle(spot)
  return { x = x - own_x, y = y - own_y, scale = width / spot.width }
end

local function back_of(document, slot, down)
  cards.turn(document, slot, down and opening.back_of(widgets.chosen_pack()) or nil)
end

-- From a pose to the thing's own place.
local function come(document, id, from, seconds, at, curve)
  local home = { x = 0, y = 0, angle = 0, scale = 1, turn = 0, opacity = 1 }
  home.seconds, home.ease = seconds, curve or ease.out
  pose.walk(document, id, { from = from, at = at }, { home })
end

local function open_sealed(document)
  come(document, "body", { y = 46, scale = 0.94, opacity = 0 }, 0.32)
  come(document, "tells", { x = -24, opacity = 0 }, 0.24, 0.1)
  pose.enter(document, "tear", Fade, nil, 0.26)
  card_sounds.play("slide")
end

-- The strip leaves with the way it was torn, and the pack settles without it.
local function open_torn(document)
  come(document, "body", { y = -BodyDrop }, 0.4, 0, ease.settle)
  pose.lean(document, "strip", StripLean)
  pose.walk(
    document,
    "strip",
    { from = { x = -196, y = 34, angle = -StripLean - 3 } },
    { { seconds = 0.5, ease = ease.out, x = 0, y = 0, angle = 0 } }
  )
  come(document, "flash", { scale = 0.6, opacity = 0 }, 0.18)
  card_sounds.play("draw")
  card_sounds.play("turn", 0.1)
end

-- The torn pack goes down behind the cards that came out of it.
local function drop_pack(document)
  for _, id in ipairs({ "body", "strip", "flash" }) do
    local element = document:get(id)
    pose.walk(document, id, {
      done = function()
        element:set_class("leaving", false)
      end,
    }, { { seconds = Out.seconds, ease = ease.both, y = Away.drop, opacity = 0 } })
    element:set_class("leaving", true)
  end
end

local function fade_out(document, id, done)
  local element = document:get(id)
  pose.walk(document, id, {
    done = function()
      element:set_class("leaving", false)
      if done then
        done()
      end
    end,
  }, { { seconds = Gone, ease = ease.both, opacity = 0 } })
  element:set_class("leaving", true)
end

-- The cards that were there and have no place in the new drawing.
local function send_away(document, old, now)
  local at, apart = 0, math.min(Away.apart, Away.most / math.max(1, old.count))
  for slot = 0, old.count - 1 do
    if old.spots[slot] and not now.spots[slot] then
      pose.walk(document, "card-" .. slot, {
        at = at,
        done = function()
          cards.leave(document, slot, false)
        end,
      }, { { seconds = Away.seconds, ease = ease.both, y = Away.drop, opacity = 0 } })
      cards.leave(document, slot, true)
      at = at + apart
    end
  end
  for label = now.labels, old.labels - 1 do
    local element = document:get("label-" .. label)
    fade_out(document, "label-" .. label, function()
      element:set_class("hidden", label >= cards.labels())
    end)
    element:set_class("hidden", false)
  end
end

local function change_frame(document, old, now)
  if old.view == "" then
    return
  end
  for id, bare in pairs(Bare) do
    if bare[now.view] and not bare[old.view] then
      fade_out(document, id)
    elseif bare[old.view] and not bare[now.view] then
      pose.enter(document, id, Fade, { opacity = 0 })
    end
  end
end

-- Until the middle of a turn the card's back is seen.
local function show_back(document, slot, at, seconds)
  turning[slot] = true
  timeline.add({
    key = "#turn-" .. slot,
    at = at,
    seconds = seconds,
    step = function()
      back_of(document, slot, true)
    end,
    done = function()
      turning[slot] = nil
      back_of(document, slot, false)
    end,
  })
end

local function come_out(document, now)
  drop_pack(document)
  for slot = 0, cards.shown() - 1 do
    local spot = now.spots[slot]
    local at = slot * Out.apart
    local from = over(spot, MouthX, MouthY, spot.width * 0.7)
    from.angle, from.opacity = -spot.turn, 0
    come(document, "card-" .. slot, from, Out.seconds, at, ease.settle)
    card_sounds.play("draw", at)
  end
  pose.enter(document, "opening-title", Fade, nil, 0.2)
end

-- The SS goes back to its place in the fan, and the other cards are there again.
local function back_to_fan(document, old, now)
  for slot = 0, cards.shown() - 1 do
    local spot, before = now.spots[slot], old.spots[slot]
    local from = { y = 16, opacity = 0 }
    if before then
      local x, y = middle(before)
      from = over(spot, x, y, before.width)
      from.angle = -spot.turn
    end
    come(document, "card-" .. slot, from, Lay.seconds, 0, before and ease.both or ease.out)
  end
  card_sounds.play("slide")
end

local function open_backs(document, old, now)
  if old.stage == "shown" and old.pack == now.pack then
    back_to_fan(document, old, now)
  else
    come_out(document, now)
  end
end

-- The SS comes from its place in the fan to stand alone.
local function open_shown(document, old, now)
  local slot = cards.cursor()
  local spot, before = now.spots[slot], old.spots[slot]
  local from = { scale = 0.7, opacity = 0 }
  if old.stage == "backs" and before then
    local x, y = middle(before)
    from = over(spot, x, y, before.width)
    from.angle = before.turn
    if not old.up[slot] then
      from.turn = 180
      show_back(document, slot, 0, Best.seconds / 2)
    end
  end
  come(document, "card-" .. slot, from, Best.seconds, 0, ease.both)
  pose.lean(document, "shown-badge", BadgeLean)
  come(document, "shown-badge", { scale = 1.8, opacity = 0 }, 0.22, Best.badge)
  come(document, "shown-left", { x = -26, opacity = 0 }, 0.26, Best.badge)
  come(document, "shown-right", { x = 26, opacity = 0 }, 0.26, Best.badge)
  card_sounds.play("slide")
  card_sounds.play("win", Best.badge)
end

-- What the pack gave is laid in a row: from where it was seen, else out of the pack.
local function lay_opened(document, old, now)
  for slot = 0, cards.shown() - 1 do
    local spot, before = now.spots[slot], old.view == "opening" and old.spots[slot]
    local at = slot * Lay.apart
    local from = { y = 40, opacity = 0 }
    if before then
      local x, y = middle(before)
      from = over(spot, x, y, before.width)
      from.angle = before.turn
      if old.stage == "backs" and not old.up[slot] then
        from.turn = 180
        show_back(document, slot, at, Lay.seconds / 2)
      end
    end
    come(document, "card-" .. slot, from, Lay.seconds, at, before and ease.both or ease.out)
    card_sounds.play("place", at + Lay.seconds - 0.05)
  end
  for label = 0, cards.labels() - 1 do
    pose.enter(document, "label-" .. label, Fade, nil, Lay.seconds + label * 0.03)
  end
  pose.enter(document, "gave", 0.24, { y = 16, opacity = 0 }, 0.1)
end

local function deal(document, sound)
  local count = cards.shown()
  local apart = math.min(0.02, Row.most / math.max(1, count))
  for slot = 0, count - 1 do
    if cards.is_drawn(slot) then
      come(document, "card-" .. slot, { y = 12, opacity = 0 }, Row.seconds, slot * apart)
    end
  end
  if count > 0 then
    card_sounds.play(sound)
  end
end

local Opening = {
  sealed = open_sealed,
  torn = open_torn,
  backs = open_backs,
  shown = open_shown,
}

local function change_view(document, old, now)
  local before, panel = Panels[old.view], Panels[now.view]
  local fades = before ~= nil and before ~= panel and (Open[old.view] or Open[now.view])
  change_frame(document, old, now)
  if fades then
    fade_out(document, before)
  end
  if Open[old.view] and now.view ~= "haul" then
    send_away(document, old, now)
  end
  if now.view == "opening" then
    Opening[now.stage](document, old, now)
    return
  end
  if panel == nil then
    return
  end
  -- From one page to the next the map behind must not show through.
  local paged = before ~= nil and not fades
  pose.enter(document, panel, Fade, { y = paged and 10 or 0, opacity = paged and 0.75 or 0 })
  if now.view == "opened" then
    lay_opened(document, old, now)
  elseif now.view == "card" then
    come(document, "card-0", { scale = 0.86, opacity = 0 }, 0.24)
    card_sounds.play("look_open")
  elseif old.view == "card" then
    card_sounds.play("look_close")
  else
    deal(document, now.view == "haul" and "shuffle" or "slide")
  end
end

local function turn_card(document, slot, at)
  pose.walk(document, "card-" .. slot, { from = { turn = 180 }, at = at }, {
    { seconds = Turn.seconds, ease = ease.sway, turn = 0 },
  })
  show_back(document, slot, at, Turn.seconds / 2)
  card_sounds.play("turn", at)
end

-- What was drawn anew while it turns is still seen from behind.
local function keep_turning(document)
  for slot in pairs(turning) do
    back_of(document, slot, true)
  end
end

local function turn_cards(document, old, now)
  local at = 0
  for slot = 0, cards.shown() - 1 do
    if now.up[slot] and not old.up[slot] then
      turn_card(document, slot, at)
      at = at + Turn.apart
    end
  end
  return at > 0
end

local function same_place(old, now)
  return now.view == old.view and now.stage == old.stage and now.pack == old.pack
end

function market_motion.follow(document)
  local old, now = last, read()
  last = now
  if timeline.off() then
    timeline.finish()
    return
  end
  local same = old ~= nil and same_place(old, now)
  if same then
    keep_turning(document)
  end
  if not same then
    timeline.finish()
    change_view(
      document,
      old or { view = "", stage = "", count = 0, labels = 0, spots = {}, up = {} },
      now
    )
  elseif now.stage == "backs" then
    if not turn_cards(document, old, now) and now.cursor ~= old.cursor then
      card_sounds.play("tick")
    end
  elseif now.list ~= old.list then
    timeline.finish()
    deal(document, "slide")
  elseif now.cursor ~= old.cursor then
    card_sounds.play("tick")
  end
  if now.note ~= "" and (old == nil or now.note ~= old.note) then
    pose.enter(document, "note", Fade, { y = 10, opacity = 0 })
  end
end

function market_motion.open(document)
  timeline.finish()
  last = nil
  card_sounds.open()
  market_motion.follow(document)
end

-- A text written anew, in another language, is no movement.
function market_motion.rest()
  timeline.finish()
  last = read()
end

function market_motion.tick(seconds)
  timeline.tick(timeline.counted(seconds))
end
