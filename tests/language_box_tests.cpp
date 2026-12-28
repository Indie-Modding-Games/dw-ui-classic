#include <doctest/doctest.h>

#include <algorithm>
#include <format>
#include <string>
#include <string_view>

#include "SkinSwitchFixture.hpp"
#include "game_pack_fixture.hpp"

namespace dwe::ui {
namespace {

using fixture::Screen;

constexpr int LanguageRows = 29;
constexpr int PageLanguages = 22;

std::string row(int index) {
  return std::format("language-{}", index);
}

std::string name(const Screen& screen, int index) {
  return screen.ui->elementText("main_menu", std::format("language-name-{}", index));
}

// The row of the language with this name, 0 for none.
int rowNamed(const Screen& screen, std::string_view wanted) {
  for (int index = 1; index <= LanguageRows; ++index) {
    if (name(screen, index) == wanted) {
      return index;
    }
  }
  return 0;
}

int languageCount(const Screen& screen) {
  int count = 0;
  while (count < LanguageRows && !name(screen, count + 1).empty()) {
    ++count;
  }
  return count;
}

void openLanguageBox(Screen& screen, std::string_view skin) {
  screen.skin(skin);
  screen.ui->setSetting("title.boot", true);
  screen.ui->setSetting("title.language_first", true);
  screen.ui->show("main_menu", true);
  screen.frames();
}

} // namespace

TEST_CASE("the language box lists every language in its own language, two columns a page") {
  for (const std::string_view skin : {"original", "ribbon", "pixel", "devvago"}) {
    CAPTURE(skin);
    Screen screen{"main_menu"};
    openLanguageBox(screen, skin);
    REQUIRE(screen.ui->elementHasClass("main_menu", "language-box", "compact"));
    CHECK(screen.ui->elementHasClass("main_menu", "language-box", "columns"));
    for (const std::string_view native :
         {"CATALÀ", "BAHASA INDONESIA", "ITALIANO", "日本語", "РУССКИЙ", "УКРАЇНСЬКА", "繁體中文",
          "POLSKI", "NEDERLANDS", "TÜRKÇE", "BAHASA MELAYU", "FILIPINO", "PORTUGUÊS (PORTUGAL)",
          "SVENSKA", "DANSK", "SUOMI", "SRPSKI"}) {
      CAPTURE(native);
      CHECK(rowNamed(screen, native) > 0);
    }
    const int count = languageCount(screen);
    REQUIRE(count > PageLanguages);
    CHECK_FALSE(screen.ui->elementHasClass("main_menu", row(PageLanguages), "hidden"));
    CHECK(screen.ui->elementHasClass("main_menu", row(PageLanguages + 1), "hidden"));
    CHECK_FALSE(screen.ui->elementHasClass("main_menu", "language-pages", "hidden"));
    const int pages = (count + PageLanguages - 1) / PageLanguages;
    CHECK(screen.ui->elementText("main_menu", "language-page") == std::format("1/{}", pages));
    const auto box = screen.ui->elementRect("main_menu", "language-box");
    const auto first = screen.ui->elementRect("main_menu", row(1));
    const auto second = screen.ui->elementRect("main_menu", row(2));
    const auto last = screen.ui->elementRect("main_menu", row(PageLanguages - 1));
    const auto turn = screen.ui->elementRect("main_menu", "language-pages");
    const auto start = screen.ui->elementRect("main_menu", "language-done");
    REQUIRE((box && first && second && last && turn && start));
    CHECK(box->top >= 0.0F);
    CHECK(box->bottom <= 720.0F);
    CHECK(second->top == doctest::Approx(first->top));
    CHECK(second->left > first->right - 1.0F);
    CHECK(last->left == doctest::Approx(first->left));
    CHECK(turn->top >= last->bottom - 1.0F);
    CHECK(start->top >= turn->bottom - 1.0F);
    CHECK(start->bottom <= box->bottom);
  }
}

TEST_CASE("the arrows move through the language box as a grid, turning its pages") {
  Screen screen{"main_menu"};
  openLanguageBox(screen, "original");
  const int count = languageCount(screen);
  REQUIRE(count > PageLanguages);
  REQUIRE(screen.ui->focusedElementId("main_menu") == row(1));
  screen.press(input::keys::Right);
  CHECK(screen.ui->focusedElementId("main_menu") == row(2));
  screen.press(input::keys::Right);
  CHECK(screen.ui->focusedElementId("main_menu") == row(std::min(count, PageLanguages + 1)));
  CHECK(screen.ui->elementHasClass("main_menu", row(1), "hidden"));
  CHECK(screen.ui->elementText("main_menu", "language-page").starts_with("2/"));
  screen.press(input::keys::Left);
  CHECK(screen.ui->focusedElementId("main_menu") == row(2));
  CHECK_FALSE(screen.ui->elementHasClass("main_menu", row(1), "hidden"));
  screen.press(input::keys::Down);
  CHECK(screen.ui->focusedElementId("main_menu") == row(4));
  screen.press(input::keys::Left);
  CHECK(screen.ui->focusedElementId("main_menu") == row(3));
  screen.press(input::keys::Up);
  CHECK(screen.ui->focusedElementId("main_menu") == row(1));
  screen.press(input::keys::Up);
  CHECK(screen.ui->focusedElementId("main_menu") == row(1));
  for (int step = 0; step < PageLanguages / 2; ++step) {
    screen.press(input::keys::Down);
  }
  CHECK(screen.ui->focusedElementId("main_menu") == row(PageLanguages + 1));
  CHECK_FALSE(screen.ui->elementHasClass("main_menu", row(PageLanguages + 1), "hidden"));
  for (int step = 0; step < LanguageRows; ++step) {
    screen.press(input::keys::Down);
  }
  CHECK(screen.ui->focusedElementId("main_menu") == "language-done");
  screen.press(input::keys::Up);
  CHECK(screen.ui->focusedElementId("main_menu") == row(count));
}

TEST_CASE("the arrows beside the page number turn the language box's pages with the pointer") {
  Screen screen{"main_menu"};
  openLanguageBox(screen, "devvago");
  REQUIRE(languageCount(screen) > PageLanguages);
  REQUIRE(skintest::clickElement(*screen.ui, "main_menu", "language-next"));
  screen.frames(2);
  CHECK(screen.ui->elementText("main_menu", "language-page").starts_with("2/"));
  CHECK(screen.ui->focusedElementId("main_menu") == row(PageLanguages + 1));
  CHECK(screen.ui->elementHasClass("main_menu", row(1), "hidden"));
  REQUIRE(skintest::clickElement(*screen.ui, "main_menu", "language-prev"));
  screen.frames(2);
  CHECK(screen.ui->elementText("main_menu", "language-page").starts_with("1/"));
  CHECK(screen.ui->focusedElementId("main_menu") == row(1));
}

} // namespace dwe::ui
