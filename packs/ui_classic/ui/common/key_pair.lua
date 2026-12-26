-- The two keys of a hint that goes both ways. A pad's stick gives both, so it shows once.

key_pair = {}

-- Hides the second key while its action is on the same control as the first one's, and says so.
function key_pair.show_once(document, second_id, first_action, second_action)
  local element = document:get(second_id)
  local same = ui.prompt(first_action) == ui.prompt(second_action)
  if same then
    element:set_property("display", "none")
  else
    element:remove_property("display")
  end
  return same
end
