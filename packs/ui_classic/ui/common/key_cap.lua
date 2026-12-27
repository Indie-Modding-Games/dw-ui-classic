-- The caps of the keys a screen tells (key_caps.rcss): the arrow keys drawn, for no font of the
-- game has them, Escape for what cancels, which on a keyboard also sits on Ctrl, and a pad's
-- triggers and sticks by their mark (pad_key.lua, which a document links before this).

key_cap = {}

local Arrows = { "left", "right", "up", "down" }

-- With the keys the player has not changed.
local function told(action)
  local escape = ui.prompt("settings") == t("prompt.key.escape")
  if action == "cancel" and escape and ui.prompt("cancel") == t("prompt.key.ctrl") then
    return "settings"
  end
  return action
end

function key_cap.draw(document, id, action)
  local element, key = document:get(id), told(action)
  pad_key.set(document, id, key)
  local shown = ui.prompt(key)
  for _, arrow in ipairs(Arrows) do
    local drawn = shown == t("prompt.key." .. arrow)
    element:set_class("arrow-" .. arrow, drawn)
    if drawn then
      element:set_text("")
    end
  end
end
