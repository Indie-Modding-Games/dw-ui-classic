#!/usr/bin/env bash
# dw-engine's tests of the screens, run on this checkout: every screen against the UI contract, the
# labels that must fit and the type scale, in every skin and language.
#   checks/screen_tests.sh [dw-engine checkout]   (default: the engine submodule)
# The checkout holds a CI build of the test programs (PRESET=ci dev.sh build --target dwe_ui_tests
# dwe_ui_rmlui_tests dwe_game_tests dwe_ui_contract_tests). The tests read this checkout's packs through DWE_UI_PACKS,
# copied under the engine's build folder because its development container only mounts the engine.
set -euo pipefail
repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
engine="$(cd "${1:-$repo/engine}" && pwd)"
build="$engine/build/ci"
packs="$build/ui-under-test"

rm -rf "$packs"
mkdir -p "$packs"
cp -r "$repo/packs/." "$packs/"

rmlui_files="*ScreenLabelFitTests.cpp,*MenuLabelFitTests.cpp,*HudLabelFitTests.cpp,*hud_fit_tests.cpp"
rmlui_files+=",*PagedListFitTests.cpp,*MapBarFitTests.cpp,*long_names_tests.cpp,*type_scale_tests.cpp,*literal_text_tests.cpp"
rmlui_files+=",*ShippedSkinFilesTests.cpp,*SkinCatalogTests.cpp,*BattleNumbersTests.cpp"
rmlui_files+=",*BattleOpeningTests.cpp"
ui_files="*ui_addon_tests.cpp,*ui_contract_tests.cpp"
game_files="*game_documents_tests.cpp,*ui_contract_tests.cpp,*world_map_tests.cpp"
game_files+=",*UiInterfaceRulesTests.cpp,*ScreenContractTests.cpp"
contract_files="*CommandConstantsTests.cpp"

# The label tests take the longest: they run in four parts, next to the others.
PRESET=ci "$engine/packages/tooling/dev.sh" shell -c "
  set -u
  export DWE_UI_PACKS='$packs' SDL_AUDIO_DRIVER=dummy SDL_VIDEO_DRIVER=dummy
  pids=''
  '$build/packages/engine/ui/dwe_ui_tests' --source-file='$ui_files' & pids=\"\$pids \$!\"
  '$build/apps/game/dwe_game_tests' --source-file='$game_files' & pids=\"\$pids \$!\"
  '$build/packages/ui_contract/dwe_ui_contract_tests' --source-file='$contract_files' & pids=\"\$pids \$!\"
  for part in 1 2 3 4; do
    '$build/packages/engine/ui_rmlui/dwe_ui_rmlui_tests' --source-file='$rmlui_files' --dwe-shard=\$part/4 &
    pids=\"\$pids \$!\"
  done
  status=0
  for pid in \$pids; do wait \$pid || status=1; done
  exit \$status"
