#!/usr/bin/env bash
# dw-engine's tests of the screens, run on this checkout: every screen against the UI contract, the
# labels that must fit and the type scale, in every skin and language.
#   checks/screen_tests.sh <runner folder> <dw-engine checkout>
# The runner folder holds dw-engine's test programs of the release in engine.ref (dwe_ui_tests,
# dwe_game_tests, dwe_ui_contract_tests); the checkout is dw-engine at that release, for its game
# pack, translations and test mods.
set -euo pipefail
repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
runner="$(cd "${1:?runner folder}" && pwd)"
engine="$(cd "${2:?dw-engine checkout}" && pwd)"

export DWE_UI_PACKS="$repo/packs"
export DWE_GAME_PACK="$engine/packages/content/packs/game"
export DWE_SOURCE_ROOT="$engine"
export SDL_AUDIO_DRIVER=dummy SDL_VIDEO_DRIVER=dummy

ui_files=(
  "*ScreenLabelFitTests.cpp" "*MenuLabelFitTests.cpp" "*HudLabelFitTests.cpp" "*hud_fit_tests.cpp"
  "*long_names_tests.cpp" "*type_scale_tests.cpp" "*literal_text_tests.cpp"
  "*ShippedSkinFilesTests.cpp" "*ui_addon_tests.cpp"
)
game_files=("*game_documents_tests.cpp" "*ui_contract_tests.cpp" "*world_map_tests.cpp")
contract_files=("*CommandConstantsTests.cpp")

join() {
  local IFS=,
  echo "$*"
}

status=0
"$runner/dwe_ui_tests" --source-file="$(join "${ui_files[@]}")" || status=1
"$runner/dwe_game_tests" --source-file="$(join "${game_files[@]}")" || status=1
"$runner/dwe_ui_contract_tests" --source-file="$(join "${contract_files[@]}")" || status=1
exit "$status"
