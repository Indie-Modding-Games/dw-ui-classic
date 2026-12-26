-- The pause box (utils2.c: handlePause): the box itself is the document's. Under it the engine
-- names the key that goes on and, where the options can open, theirs, on the device in use
-- (apps/docs/modules/apps/game.md, «In-game options»).

local options_open = true

local function refresh_hint(document)
  local resume = "{prompt:pause} " .. t("pause_menu.continue")
  document:get("hint-resume"):set_prompt_text(resume)
  local options = t("pause_menu.settings_hint", { key = "{prompt:settings}" })
  document:get("hint-options"):set_prompt_text(options_open and options or "")
  document:get("hint-options"):set_class("hidden", not options_open)
end

function on_show(document, arguments)
  options_open = arguments == nil or arguments.options ~= false
  refresh_hint(document)
end

function on_device(document)
  refresh_hint(document)
end

function on_language(document)
  refresh_hint(document)
end
