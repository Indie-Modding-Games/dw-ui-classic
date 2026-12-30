#include <ActionMap.hpp>
#include <InputState.hpp>
#include <LocalizationCatalog.hpp>
#include <Ui.hpp>

#include <doctest/doctest.h>

#include <format>
#include <memory>
#include <string>
#include <string_view>

#include "SkinSwitchFixture.hpp"

namespace dwe::ui::skintest {

namespace {

// Publishes a city of that many residents as the game does (apps/game/src/player_city.cpp).
void publishCity(Ui& ui, int residents) {
  std::string species;
  std::string ones;
  for (int i = 0; i < residents; ++i) {
    species += std::format("{}{}", i == 0 ? "" : ",", i + 3);
    ones += i == 0 ? "1" : ",1";
  }
  for (const std::string_view list : {"levels", "points", "recruited"}) {
    ui.setSetting(std::format("player.city.{}", list), ones);
  }
  ui.setSetting("player.city.species", species);
}

} // namespace

TEST_CASE("a city with an expansion's residents shows every one of them") {
  Content content;
  const localization::Catalog texts = catalogIn(mountWithOriginalArt(content), "en");
  const std::unique_ptr<Ui> ui = createUi(*content.files, texts);
  input::InputState input{input::defaultActionMap()};
  loadScreens(*ui);
  publishCity(*ui, 60);
  ui->show("pause_menu", true);
  settle(*ui, input, 30);
  CHECK_FALSE(ui->elementHasClass("pause_menu", "panel", "city-many"));
  CHECK(ui->elementText("pause_menu", "city-residents") == "60/60");

  publishCity(*ui, 70);
  settle(*ui, input, 30);
  CHECK(ui->elementHasClass("pause_menu", "panel", "city-many"));
  CHECK(ui->elementText("pause_menu", "city-residents") == "70/70");
  CHECK_FALSE(ui->elementHasClass("pause_menu", "city-cell-69", "hidden"));
  CHECK(ui->elementHasClass("pause_menu", "city-cell-70", "hidden"));
}

} // namespace dwe::ui::skintest
