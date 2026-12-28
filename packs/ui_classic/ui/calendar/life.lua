-- What moves on the page: none of it when the player asked for less motion, half of it under a
-- finger or on the performance preset.

life = {}

local Seasons = { "spring", "summer", "autumn", "winter" }

function life.draw(document)
  local page = document:get("page")
  local season = slabs.season()
  for _, name in ipairs(Seasons) do
    page:set_class(name, name == season)
  end
  page:set_class("life", ui.setting("reduced_motion") ~= true)
  page:set_class("lean", touch_input.active() or ui.setting("graphics_preset") == "performance")
end
