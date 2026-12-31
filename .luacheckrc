-- luacheck's settings for the screens' Lua (packs/*/ui/). The globals below are the engine's UI API
-- and the screens' shared helpers; any other global is an error. dw-engine keeps the twin of this
-- file for its own Lua (its .luacheckrc).
std = "lua54"
max_line_length = 100
-- An argument a callback's signature needs but its body does not use starts with an underscore.
ignore = { "212/_.*" }

-- An interface document runs in an environment of its own (dw-engine's packages/engine/ui/src/scripting.cpp). The game
-- gives it the ui table, t() and document_name, and calls the functions it defines at the top:
-- on_show, on_action, on_tick and the rest, and the handlers its markup names, so a function it
-- defines at the top is not unused.
files["packs/*/ui/**/*.lua"] = {
  allow_defined_top = true,
  ignore = { "131" },
  read_globals = {
    "ui", "t", "document_name", "skin_choice", "original_box", "bag_slot", "game_options",
    "panel_enter", "fit_text", "screen_fit", "title_picture", "touch_input", "hud_digits", "hud",
    "hooks",
    "clock", "field", "partner", "bag", "player", "options", "battle", "versus", "story", "dialog",
    "naming", "online", "talk_wait", "carer", "text_field_prompts", "commands", "option_ids",
    "lists", "battle_widgets", "game_menu", "paged_list", "value_line", "online_screen", "tournament_screen", "coop_screen",
    "carer_level", "weather", "stages", "covered", "disc_art",
    "key_pair",
    "pad_key",
  },
}

-- The world map's modules, one global each, loaded by its document before its script (ui/world_map/).
files["packs/*/ui/world_map/*.lua"] = {
  globals = {
    "map_text", "map_portraits", "map_names", "map_marks", "map_card", "map_panels", "map_bars",
  },
}

-- The HUD's presenter, which its view reads (ui/hud/presenter.lua, ui/hud/view.lua).
files["packs/*/ui/hud/presenter.lua"] = {
  globals = { "hud" },
}

-- The HUD's view, which draws through the helpers its document loads before it (ui/hud/alerts.lua,
-- ui/hud/bubble.lua, ui/hud/farm.lua, ui/hud/clock.lua).
files["packs/*/ui/hud/view.lua"] = {
  read_globals = { "hud_alerts", "hud_bubble", "hud_farm", "hud_clock" },
}

-- The partner's bubble, which draws its care alerts through ui/hud/alerts.lua.
files["packs/*/ui/hud/bubble.lua"] = {
  read_globals = { "hud_alerts" },
}

-- The title screen's slot list, which writes a save's texts through the helper its document loads
-- before it (ui/save_slots/texts.lua).
files["packs/*/ui/save_slots/logic.lua"] = {
  read_globals = { "slot_texts" },
}

-- The DevVago skin's need cards: the only script a skin brings, this one's own hud document links
-- it after the shared view's to draw its percentages over the panels (it wraps on_show).
files["packs/*/ui/skins/devvago/hud/values.lua"] = {
  read_globals = { "on_show" },
}

-- The skin entry the main menu and the pause menu share, loaded into both documents.
files["packs/*/ui/common/ui_skin_choice.lua"] = {
  globals = { "skin_choice" },
}

-- The original look's animated boxes, loaded into the menus that open and close them.
files["packs/*/ui/common/original_box.lua"] = {
  globals = { "original_box" },
}

-- The menu panel's short fade when a document opens (only the look), loaded into the menus.
files["packs/*/ui/common/panel_enter.lua"] = {
  globals = { "panel_enter" },
}

-- The game options the menus share, loaded into the documents that show them.
files["packs/*/ui/common/game_options.lua"] = {
  globals = { "game_options" },
}

-- The text that shrinks to fit its room, loaded into the documents that need it.
files["packs/*/ui/common/fit_text.lua"] = {
  globals = { "fit_text" },
}

-- The confirm and cancel prompts of a screen with a text field.
files["packs/*/ui/common/text_field_prompts.lua"] = {
  globals = { "text_field_prompts" },
}

files["packs/*/ui/common/talk_wait.lua"] = {
  globals = { "talk_wait" },
}

-- The carer's level, score and bar, loaded into the cleanup HUD and the achievements screen.
files["packs/*/ui/common/carer_level.lua"] = {
  globals = { "carer_level" },
}

-- A menu page another screen opens over, and the drawings that stand in for the disc's pictures.
files["packs/*/ui/common/covered.lua"] = {
  globals = { "covered" },
}

files["packs/*/ui/common/disc_art.lua"] = {
  globals = { "disc_art" },
}

files["packs/*/ui/common/touch_input.lua"] = {
  globals = { "touch_input" },
}

-- A box kept whole inside the window, loaded into the documents with a box at the original's place.
files["packs/*/ui/common/screen_fit.lua"] = {
  globals = { "screen_fit" },
}

-- The title's pictures filling the window, loaded into the documents drawn over them.
files["packs/*/ui/common/title_picture.lua"] = {
  globals = { "title_picture" },
}

-- A bar's value as the original's HUD digits, loaded into the versus HUD and the battle.
files["packs/*/ui/common/hud_digits.lua"] = {
  globals = { "hud_digits" },
}

-- One bag slot (icon, name, count), loaded into the documents that list the bag.
files["packs/*/ui/common/bag_slot.lua"] = {
  globals = { "bag_slot" },
}

-- The list helpers the menus share (a pool of rows, a scrolled window over a list).
files["packs/*/ui/common/lists.lua"] = {
  globals = { "lists" },
}

-- What the battle and the versus HUD both draw (ui/common/battle/).
files["packs/*/ui/common/battle/*.lua"] = {
  globals = { "battle_widgets" },
}

-- A screen split into files: each file holds one module of the screen's folder, which its main.lua
-- and the other files of the folder use; main.lua defines the document's entry points.
files["packs/*/ui/pause_menu/**/*.lua"] = {
  globals = {
    "pause_state", "pause_tabs", "pause_options", "pause_chart_layout", "pause_chart_page",
    "pause_chart_detail", "pause_chart_requirements", "pause_player", "pause_city", "pause_clock",
    "pause_actions", "pause_vitals", "pause_perks",
  },
}

files["packs/*/ui/battle/**/*.lua"] = {
  globals = {
    "battle_state", "battle_strip", "battle_stance", "battle_cursor", "battle_hp_bars",
    "battle_allies", "battle_damage", "battle_anger", "battle_shout", "battle_folder",
    "battle_zones", "battle_panels", "battle_finisher", "battle_end_rows", "battle_ending",
    "battle_commands", "battle_weather",
  },
}

files["packs/*/ui/partner_menu/**/*.lua"] = {
  globals = {
    "partner_state", "partner_slots", "partner_status", "partner_meters", "partner_tech",
    "partner_extras", "partner_traits", "partner_pages",
  },
}

files["packs/*/ui/collections/*.lua"] = {
  globals = { "collection_medals", "collection_cups" },
}

files["packs/*/ui/card_duel/**/*.lua"] = {
  globals = {
    "battle_motion",
    "board",
    "card_face",
    "ease",
    "effects",
    "guide_view",
    "hand_fan",
    "lesson_view",
    "living_events",
    "living_figures",
    "living_lights",
    "living_moves",
    "living_pieces",
    "living_specks",
    "living_table",
    "living_tables",
    "loose",
    "panels",
    "places",
    "pose",
    "table_motion",
    "table_view",
    "timeline",
    "travel",
    "turn_view",
  },
}

-- The card hub, whose buttons come in with the duel table's movements.
files["packs/*/ui/card_duel_hub/*.lua"] = {
  read_globals = { "card_sounds", "pose", "timeline" },
}

-- The card pack shop's views (ui/card_market/), which draw through the duel's cards.
files["packs/*/ui/card_market/*.lua"] = {
  globals = { "album", "cards", "inside", "market_motion", "opening", "rack", "widgets" },
  read_globals = { "card_face", "card_sounds", "ease", "key_cap", "pose", "timeline" },
}

-- The deck builder's parts (ui/card_deck/), which draw through the duel's cards.
files["packs/*/ui/card_deck/*.lua"] = {
  globals = { "board", "collection", "deck", "deck_motion", "picked", "windows" },
  read_globals = { "card_face", "card_sounds", "ease", "key_cap", "pose", "timeline" },
}

files["packs/*/ui/main_menu/*.lua"] = {
  globals = { "main_menu_language", "main_menu_press", "main_menu_scenery" },
}


-- The developer menu: its pages, the cursor between their controls and what they ask of the game, loaded before the
-- logic (ui/dev_menu/document.rml).
files["packs/*/ui/dev_menu/*.lua"] = {
  globals = {
    "dev_facts", "dev_cursor", "dev_quick", "dev_calendar", "dev_grid", "dev_values", "refresh_menu", "open_section",
    "close_menu", "save_now",
  },
}
