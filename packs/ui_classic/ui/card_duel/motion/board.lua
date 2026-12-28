-- The table as it was last drawn, kept to see what a change moved: each side's cards by place, the
-- hand and the page.

board = {}

local number = card_face.number
local Sides = { [0] = "you", [1] = "rival" }

local function cards(prefix)
  local list = {}
  for place = 0, number(prefix .. ".count") - 1 do
    list[place] = card_face.read(prefix .. "." .. place)
  end
  return list
end

local function oldest_first(list, count)
  local turned = {}
  for place = 0, count - 1 do
    turned[place] = list[count - 1 - place]
  end
  return turned
end

local function read_side(side)
  local prefix = "card_duel.side." .. side
  return {
    back = ui.setting(prefix .. ".back"),
    active = card_face.read(prefix .. ".active", prefix),
    support = card_face.read(prefix .. ".played"),
    trash = card_face.read(prefix .. ".discard_top"),
    below = cards(prefix .. ".below"),
    below_count = number(prefix .. ".below.count"),
    charged = oldest_first(cards(prefix .. ".points_card"), number(prefix .. ".points_card.count")),
    charged_count = number(prefix .. ".points_card.count"),
    points = number(prefix .. ".points"),
    deck = number(prefix .. ".deck"),
    discard = number(prefix .. ".discard"),
    cards = number(prefix .. ".hand"),
    hp = number(prefix .. ".hp"),
    hp_full = number(prefix .. ".hp_full"),
    hp_lost = number(prefix .. ".hp_lost"),
    wins = number(prefix .. ".wins"),
    choice = number(prefix .. ".choice"),
  }
end

function board.read()
  local now = {
    page = ui.setting("card_duel.note.kind") or "",
    page_side = ui.setting("card_duel.note.side") or "you",
    pages = number("card_duel.notes"),
    round = number("card_duel.round"),
    step = ui.setting("card_duel.step") or "",
    stage = ui.setting("card_duel.stage") or "",
    result = ui.setting("card_duel.result") or "",
    choosing = number("card_duel.choosing"),
    hand = {},
  }
  for side, who in pairs(Sides) do
    now[who] = read_side(side)
  end
  for slot = 0, 3 do
    now.hand[slot] = card_face.read("card_duel.hand." .. slot)
  end
  return now
end

-- Whether two boards are the same moment: the cursor and the panels change without the board.
function board.same(one, other)
  local function side(of)
    return table.concat({
      of.active and of.active.id or -1,
      of.support and of.support.id or -1,
      of.below_count,
      of.charged_count,
      of.deck,
      of.discard,
      of.cards,
      of.hp,
      of.hp_lost,
      of.wins,
    }, " ")
  end
  return one.pages == other.pages
    and one.page == other.page
    and one.round == other.round
    and one.step == other.step
    and one.choosing == other.choosing
    and side(one.you) == side(other.you)
    and side(one.rival) == side(other.rival)
end
