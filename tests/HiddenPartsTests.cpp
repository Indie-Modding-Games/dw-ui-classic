// A part the logic hides is not drawn: a `display` of its own in a skin or the structure used to
// beat the shared `.hidden` rule and leave it on the screen.

#include <Ui.hpp>

#include <doctest/doctest.h>

#include <format>
#include <string>
#include <string_view>

#include "LabelFitFixture.hpp"

namespace dwe::ui::labelfit {

TEST_CASE("the naming box drops the hints that do not apply with a keyboard") {
  const auto screen = screenIn("naming_box", "es");
  for (const std::string_view skin : Skins) {
    CAPTURE(skin);
    screen->skin(skin);
    screen->ui->setSetting("naming_box.pages", 1.0);
    screen->ui->show("naming_box", true);
    screen->frames(10);
    CHECK(screen->ui->elementShown("naming_box", "hint-accept"));
    for (const std::string_view hint : {"hint-write", "hint-clear", "hint-page"}) {
      CAPTURE(hint);
      CHECK_FALSE(screen->ui->elementShown("naming_box", hint));
    }
    screen->ui->hide("naming_box");
    screen->frames(1);
  }
}

TEST_CASE("the haggle's «no offers yet» goes with the first offer") {
  const auto screen = screenIn("shop_haggle", "es");
  for (const std::string_view skin : Skins) {
    screen->skin(skin);
    for (const int offers : {0, 1}) {
      CAPTURE(skin);
      CAPTURE(offers);
      screen->ui->setSetting("shop_haggle.offers", static_cast<double>(offers));
      screen->ui->show("shop_haggle");
      screen->frames(10);
      CHECK(screen->ui->elementShown("shop_haggle", "haggle-no-offers") == (offers == 0));
      CHECK(screen->ui->elementShown("shop_haggle", "offer-1") == (offers == 1));
      screen->ui->hide("shop_haggle");
      screen->frames(1);
    }
  }
}

TEST_CASE("the shop draws only the choices and the rows it has") {
  const auto screen = screenIn("shop_menu", "es");
  for (const std::string_view skin : Skins) {
    screen->skin(skin);
    for (const std::string_view phase : {"choice", "list"}) {
      CAPTURE(skin);
      CAPTURE(phase);
      screen->ui->setSetting("shop.mode", std::string{"buy"});
      screen->ui->setSetting("shop.phase", std::string{phase});
      screen->ui->setSetting("shop.choice_count", 2.0);
      screen->ui->setSetting("shop.rows", 2.0);
      for (const int row : {0, 1}) {
        screen->ui->setSetting(std::format("shop.row.{}.name", row), std::string{"shop.buy"});
        screen->ui->setSetting(std::format("shop.row.{}.enabled", row), true);
      }
      screen->ui->show("shop_menu");
      screen->frames(10);
      const bool choosing = phase == "choice";
      CHECK(screen->ui->elementShown("shop_menu", "choice-2") == choosing);
      CHECK_FALSE(screen->ui->elementShown("shop_menu", "choice-3"));
      CHECK(screen->ui->elementShown("shop_menu", "row-2") == !choosing);
      CHECK_FALSE(screen->ui->elementShown("shop_menu", "row-3"));
      screen->ui->hide("shop_menu");
      screen->frames(1);
    }
  }
}

} // namespace dwe::ui::labelfit
