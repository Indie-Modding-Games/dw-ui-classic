-- The names of the actions on the controls page: the word the game's own screens use for each, and
-- controls.<action> for the ones that have none.

action_labels = {}

local Known = {
  move_up = "prompt.key.up",
  move_down = "prompt.key.down",
  move_left = "prompt.key.left",
  move_right = "prompt.key.right",
  sprint = "pause_menu.sprint",
  confirm = "common.accept",
  cancel = "common.back",
  menu = "hud.menu",
  pause = "pause_menu.title.main",
  settings = "pause_menu.title.options",
  care = "care_menu.title",
  world_map = "world_map.title",
  scoop = "poop_care.prompt.scoop",
  help = "shop_job.haggle.rules",
  battle_stance_aggressive = "battle.stance.aggressive",
  battle_stance_defend = "battle.stance.guard",
  battle_stance_hold = "battle.stance.hold",
  battle_stance_distance = "battle.stance.distance",
  battle_speed = "pause_menu.battle_speed",
  map_zoom_out = "world_map.zoom_out",
  map_goal = "world_map.goal",
  map_filters = "card_deck.hint.filters",
  map_back = "common.back",
  card_charge = "card_duel.hint.charge",
  card_look = "card_duel.hint.look",
  deck_remove = "card_deck.hint.remove",
  deck_filters = "card_deck.hint.filters",
  deck_complete = "card_deck.menu.complete",
  deck_rename = "card_deck.menu.rename",
  deck_menu = "card_deck.hint.menu",
}

local Numbered = {
  alt = { "controls.extra", 1 },
  extra = { "controls.extra", 2 },
  battle_slot_1 = { "controls.slot", 1 },
  battle_slot_2 = { "controls.slot", 2 },
  battle_slot_3 = { "controls.slot", 3 },
  battle_slot_4 = { "controls.slot", 4 },
}

function action_labels.name(action)
  local numbered = Numbered[action]
  if numbered ~= nil then
    return t(numbered[1], { number = numbered[2] })
  end
  return t(Known[action] or "controls." .. action)
end

function action_labels.group(group)
  return t(group == "map" and "world_map.title" or "controls.group." .. group)
end

-- "Confirm, Pause" for the actions of a setting's text.
function action_labels.list(actions)
  local names = {}
  for action in string.gmatch(actions, "%S+") do
    names[#names + 1] = action_labels.name(action)
  end
  return table.concat(names, ", ")
end
