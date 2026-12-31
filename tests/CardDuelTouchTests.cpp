// The card mode's look for fingers: the arrows beside a card shown large, the
// labels of the two piles side by side and the buttons of the first screen.

#include <Ui.hpp>

#include <doctest/doctest.h>

#include <string>
#include <string_view>
#include <tuple>
#include <variant>
#include <vector>

#include "LabelFitFixture.hpp"
#include "ScreenChecks.hpp"

namespace dwe::ui::labelfit {

namespace {

constexpr std::string_view TouchTable = "card_duel";
constexpr std::string_view TouchHub = "card_duel_hub";
constexpr int TouchWidth = 1600;
constexpr int TouchHeight = 720;

void useFingers(Screen& screen) {
  screen.ui->handleEvent(platform::WindowResized{.width = TouchWidth, .height = TouchHeight});
  screen.input.handle(platform::GamepadConnected{
      .id = 1, .family = platform::GamepadFamily::Touch, .name = "touch"});
}

void openTable(Screen& screen) {
  screen.ui->setSetting("card_duel.view", std::string{"duel"});
  for (const std::string_view who : {"you", "rival"}) {
    const std::string side = "card_duel." + std::string{who};
    screen.ui->setSetting(side + ".deck", 26.0);
    screen.ui->setSetting(side + ".discard", 12.0);
  }
  screen.ui->setSetting("card_duel.revision", 1.0);
  screen.ui->show(TouchTable, true);
  screen.frames(5);
}

void showLargeCard(Screen& screen) {
  screen.ui->setSetting("card_duel.details", 1.0);
  screen.ui->setSetting("card_duel.detail.card", 1.0);
  screen.ui->setSetting("card_duel.detail.kind", std::string{"creature"});
  screen.ui->setSetting("card_duel.detail.count", 3.0);
  screen.ui->setSetting("card_duel.revision", 2.0);
  screen.frames(30);
  std::ignore = screen.ui->takeCommands();
}

std::vector<std::string> tap(Screen& screen, std::string_view element) {
  const auto at = screen.ui->elementCenter(TouchTable, element);
  REQUIRE_MESSAGE(at.has_value(), element);
  fixture::clickAt(screen, *at);
  std::vector<std::string> actions;
  for (const UiCommand& command : screen.ui->takeCommands()) {
    if (command.name == "card_duel_action") {
      actions.push_back(std::get<std::string>(command.value));
    }
  }
  return actions;
}

} // namespace

TEST_CASE("a finger turns the card shown large with the arrows beside it") {
  Screen screen{TouchTable, "en"};
  openTable(screen);
  showLargeCard(screen);
  CHECK_FALSE(screen.ui->elementShown(TouchTable, "info-next"));
  useFingers(screen);
  screen.frames(5);
  CHECK(tap(screen, "info-next") == std::vector<std::string>{"right"});
  CHECK(tap(screen, "info-previous") == std::vector<std::string>{"left"});
}

TEST_CASE("the card mode's first screen has finger-sized buttons inside its panel in every skin") {
  for (const std::string_view language : {"es", "de", "el"}) {
    CAPTURE(language);
    const auto screen = screenIn(TouchHub, language);
    screen->ui->setSetting("card_duel_hub.cards", true);
    useFingers(*screen);
    for (const std::string_view skin : Skins) {
      CAPTURE(skin);
      screen->skin(skin);
      screen->ui->show(TouchHub, true);
      screen->frames(60);
      CHECK_FALSE(screen->ui->elementShown(TouchHub, "prompts"));
      const auto panel = screen->ui->elementDrawnRect(TouchHub, "panel");
      const auto text = screen->ui->elementDrawnRect(TouchHub, "coming");
      REQUIRE(panel.has_value());
      REQUIRE(text.has_value());
      for (const std::string_view button : {"duel", "lesson", "help", "deck", "quit"}) {
        CAPTURE(button);
        const auto drawn = screen->ui->elementDrawnRect(TouchHub, button);
        REQUIRE(drawn.has_value());
        CHECK(drawn->bottom - drawn->top >= 48.0F);
        CHECK(drawn->top >= text->bottom);
        CHECK(drawn->bottom <= panel->bottom);
        CHECK(drawn->left >= panel->left);
        CHECK(drawn->right <= panel->right);
      }
      screen->ui->hide(TouchHub);
      screen->frames(1);
    }
  }
}

TEST_CASE("the deck's label ends before the discard's in every language and skin") {
  for (const std::string_view language : Languages) {
    CAPTURE(language);
    const auto screen = screenIn(TouchTable, language);
    useFingers(*screen);
    for (const std::string_view skin : Skins) {
      CAPTURE(skin);
      screen->skin(skin);
      openTable(*screen);
      for (const std::string who : {"you", "rival"}) {
        const auto deck = screen->ui->elementDrawnRect(TouchTable, who + "-deck-tag");
        const auto discard = screen->ui->elementDrawnRect(TouchTable, who + "-discard-tag");
        REQUIRE(deck.has_value());
        REQUIRE(discard.has_value());
        CHECK(deck->right <= discard->left + 1.0F);
      }
      screen->ui->hide(TouchTable);
      screen->frames(1);
    }
  }
}

} // namespace dwe::ui::labelfit
