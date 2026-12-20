#!/usr/bin/env bash
# dw-engine's tests of the screens, run on this checkout: every screen against the UI contract, the
# labels that must fit and the type scale, in every skin and language.
#   checks/screen_tests.sh [dw-engine checkout]   (default: the engine submodule)
# The checkout holds a CI build of the test programs (PRESET=ci dev.sh build --target dwe_ui_tests
# dwe_game_tests dwe_ui_contract_tests). The tests read this checkout's packs through DWE_UI_PACKS,
# copied under the engine's build folder because its development container only mounts the engine.
set -euo pipefail
repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
engine="$(cd "${1:-$repo/engine}" && pwd)"
build="$engine/build/ci"
packs="$build/ui-under-test"

rm -rf "$packs"
mkdir -p "$packs"
cp -r "$repo/packs/." "$packs/"

ui_files="*ScreenLabelFitTests.cpp,*MenuLabelFitTests.cpp,*HudLabelFitTests.cpp,*hud_fit_tests.cpp"
ui_files+=",*long_names_tests.cpp,*type_scale_tests.cpp,*literal_text_tests.cpp"
ui_files+=",*ShippedSkinFilesTests.cpp,*ui_addon_tests.cpp"
game_files="*game_documents_tests.cpp,*ui_contract_tests.cpp,*world_map_tests.cpp"
contract_files="*CommandConstantsTests.cpp"

PRESET=ci "$engine/packages/tooling/dev.sh" shell -c "
  set -u
  export DWE_UI_PACKS='$packs' SDL_AUDIO_DRIVER=dummy SDL_VIDEO_DRIVER=dummy
  status=0
  '$build/packages/engine/ui/dwe_ui_tests' --source-file='$ui_files' || status=1
  '$build/apps/game/dwe_game_tests' --source-file='$game_files' || status=1
  '$build/packages/ui_contract/dwe_ui_contract_tests' --source-file='$contract_files' || status=1
  exit \$status"
