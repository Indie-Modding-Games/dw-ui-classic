-- A hint's key on the skin's own cap, with the mark on a pad's button in place of a long name.

pad_key = {}

function pad_key.set(document, id, action)
  local key = document:get(id)
  key:set_prompt(action)
  local symbol = key:attribute("data-prompt-symbol") or ""
  local long = ui.device() == "gamepad" and (utf8.len(ui.prompt(action)) or 0) > 2
  local face = key:has_class("glyph-face")
  local drawn = long and not face and symbol:sub(1, 1) == "@"
  local named = long and not face and symbol ~= "" and not drawn
  key:set_class("key-art", drawn)
  key:set_class("key-press", named and key:has_class("glyph-press") and symbol:sub(-1) ~= "3")
  if drawn then
    key:set_text("")
    key:set_property("decorator", "image(/glyph/modern/" .. symbol .. " contain)")
  else
    key:remove_property("decorator")
  end
  if named then
    key:set_text(symbol)
  end
end

-- Whether this look draws every key of a pad flat; the others keep the engine's drawings.
function pad_key.flat()
  return ui.device() == "gamepad" and ui.layout("pad_keys") == "flat"
end
