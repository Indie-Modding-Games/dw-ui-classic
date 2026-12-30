-- A menu page another screen opens over: it stops drawing until that screen closes, so the new
-- screen dims the world and not the page.

covered = {}

local Screens = { "calendar", "care_achievements", "collections", "notebook" }

function covered.on()
  for _, screen in ipairs(Screens) do
    if ui.is_visible(screen) then
      return true
    end
  end
  return false
end

function covered.tick(document)
  document:set_class("covered", covered.on())
end
