-- The picture behind "Press Start" follows the player's clock (title.hour, 0 to 23): the class of
-- its scene on #scrim, which the skins that have the pictures (scenery/) draw.

main_menu_scenery = {}

local scenery = main_menu_scenery
-- Each scene from its hour on; before the first one it is still night.
local Scenes = {
  { from = 5, name = "dawn" },
  { from = 8, name = "day" },
  { from = 17, name = "sunset" },
  { from = 20, name = "night" },
}

-- Day when the game does not say the hour.
function scenery.at(hour)
  if type(hour) ~= "number" then
    return "day"
  end
  local name = "night"
  for _, scene in ipairs(Scenes) do
    if hour >= scene.from then
      name = scene.name
    end
  end
  return name
end

function scenery.apply(document)
  local current = scenery.at(ui.setting("title.hour"))
  for _, scene in ipairs(Scenes) do
    document:get("scrim"):set_class("scene-" .. scene.name, scene.name == current)
  end
end
