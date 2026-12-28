#!/usr/bin/env bash
# The tests of the screens on this checkout: tests/ (every screen in every skin, size and language, the menus with
# keyboard, pad and pointer) and dw-engine's own tests that read a UI (its contract, that every screen opens).
#   checks/screen_tests.sh [dw-engine checkout] [part/parts]
# Without arguments: the engine submodule and every test. 2/8 runs the second of eight parts (ci.yml's machines).
# The checkout holds a CI build of the test programs (docs/en/editing-screens.md#checks). The tests read this
# checkout's packs through DWE_UI_PACKS, copied under the engine's build folder because its development container only
# mounts the engine.
set -euo pipefail
repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
engine="$(cd "${1:-$repo/engine}" && pwd)"
split="${2:-1/1}"
part="${split%/*}" parts="${split#*/}"
build="$engine/build/ci"
packs="$build/ui-under-test"

rm -rf "$packs"
mkdir -p "$packs"
cp -r "$repo/packs/." "$packs/"

ui_files="*ui_addon_tests.cpp,*ui_contract_tests.cpp"
game_files="*game_documents_tests.cpp,*ui_contract_tests.cpp,*world_map_tests.cpp"
game_files+=",*UiInterfaceRulesTests.cpp,*ScreenContractTests.cpp"
contract_files="*CommandConstantsTests.cpp"

# The screens take the longest, so they go in many small slices: the machines share the list and each runs as many at
# once as it has processors.
slices=128
tasks="$build/screen-tasks"
rm -rf "$tasks"
mkdir -p "$tasks"
{
  echo "ui '$build/packages/engine/ui/dwe_ui_tests' --source-file='$ui_files'"
  echo "game '$build/apps/game/dwe_game_tests' --source-file='$game_files'"
  echo "opening '$build/packages/engine/ui_rmlui/dwe_ui_rmlui_tests' --source-file='*SkinCatalogTests.cpp'"
  echo "contract '$build/packages/ui_contract/dwe_ui_contract_tests' --source-file='$contract_files'"
  for ((slice = 1; slice <= slices; slice++)); do
    echo "screens-$slice '$build/packages/engine/ui_rmlui/dwe_ui_screen_tests' --dwe-shard=$slice/$slices"
  done
} | awk -v part="$part" -v parts="$parts" 'NR % parts == part % parts' >"$tasks/list"

cat >"$tasks/run.sh" <<'RUN'
# run.sh <folder> <name> <command>: one task; its log only shows when it fails.
start=$SECONDS
bash -c "$3" >"$1/$2.log" 2>&1
case $? in
  0) result=passed ;;
  77) result=skipped ;; # every case of the slice skipped itself (dw-engine's packages/testing)
  *) result=FAILED ;;
esac
echo "$result $2 in $((SECONDS - start)) s: $(grep -a 'test cases:' "$1/$2.log" | tail -1)"
[[ $result != FAILED ]] || { cat "$1/$2.log"; exit 1; }
RUN

PRESET=ci "$engine/packages/tooling/dev.sh" shell -c "
  export DWE_UI_PACKS='$packs' SDL_AUDIO_DRIVER=dummy SDL_VIDEO_DRIVER=dummy
  sed 's/ /\n/' '$tasks/list' | tr '\n' '\0' | xargs -0 -n 2 -P \$(nproc) bash '$tasks/run.sh' '$tasks'"
