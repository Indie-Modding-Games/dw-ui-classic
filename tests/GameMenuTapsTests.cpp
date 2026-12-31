// The lists the game moves by itself (common/game_taps.lua) answer to a click,
// a tap and the wheel with the buttons that take the cursor there.

#include <doctest/doctest.h>

#include <array>
#include <string>
#include <string_view>
#include <tuple>
#include <utility>
#include <variant>
#include <vector>

#include "ScreenChecks.hpp"
#include "game_pack_fixture.hpp"

namespace dwe::ui {
namespace {

using fixture::Screen;
using Actions = std::vector<std::string>;

struct Case {
  std::string_view document;
  std::string_view settings;
  std::string_view command;
  std::string_view phase;
};

class TapScreen {
public:
  explicit TapScreen(const Case &at) : at_{at}, screen_{at.document} {
    set("phase", std::string{at.phase});
    set("total", 9.0);
    set("held", 9.0);
    set("cursor", 1.0);
    set("top", 0.0);
  }

  void set(std::string_view name, UiValue value) {
    screen_.ui->setSetting(std::string{at_.settings} + "." + std::string{name},
                           std::move(value));
  }

  void draw() {
    set("revision", ++revision_);
    screen_.ui->show(at_.document, true);
    screen_.frames(2);
    std::ignore = screen_.ui->takeCommands();
  }

  Actions tap(std::string_view element) {
    const auto at = screen_.ui->elementCenter(at_.document, element);
    REQUIRE_MESSAGE(at.has_value(), element);
    fixture::clickAt(screen_, *at);
    return sent();
  }

  Actions wheel(std::string_view element, float turn) {
    const auto at = screen_.ui->elementCenter(at_.document, element);
    REQUIRE_MESSAGE(at.has_value(), element);
    std::ignore =
        screen_.ui->handleEvent(platform::MouseMoved{.x = at->x, .y = at->y});
    std::ignore = screen_.ui->handleEvent(
        platform::MouseWheelMoved{.x = 0.0F, .y = turn});
    screen_.frames();
    return sent();
  }

  // A finger down on an element, moved so many dp in small steps, still for a
  // while and up.
  Actions drag(std::string_view element, float dp) {
    constexpr int Steps = 12;
    const auto at = screen_.ui->elementCenter(at_.document, element);
    REQUIRE_MESSAGE(at.has_value(), element);
    const auto button = [&](bool down) {
      std::ignore = screen_.ui->handleEvent(platform::MouseButtonChanged{
          .button = platform::MouseButton::Left, .down = down});
    };
    std::ignore =
        screen_.ui->handleEvent(platform::MouseMoved{.x = at->x, .y = at->y});
    button(true);
    for (int step = 1; step <= Steps; ++step) {
      const float moved =
          dp * static_cast<float>(step) / static_cast<float>(Steps);
      std::ignore = screen_.ui->handleEvent(
          platform::MouseMoved{.x = at->x, .y = at->y + moved});
      screen_.frames(1);
    }
    screen_.frames(20);
    button(false);
    screen_.frames(2);
    return sent();
  }

  Screen &screen() { return screen_; }

private:
  Actions sent() {
    Actions actions;
    for (const UiCommand &command : screen_.ui->takeCommands()) {
      if (command.name == at_.command) {
        actions.push_back(std::get<std::string>(command.value));
      }
    }
    return actions;
  }

  Case at_;
  Screen screen_;
  double revision_ = 0.0;
};

constexpr std::array Lists{
    Case{"discard_menu", "discard", "discard_action", "list"},
    Case{"merit_shop", "merit_shop", "merit_shop_action", "item_list"},
    Case{"card_shop", "card_shop", "card_shop_action", "list"},
    Case{"jukebox", "jukebox", "jukebox_action", "list"},
    Case{"bird_transport", "bird", "bird_action", "list"},
    Case{"trade_menu", "trade", "trade_action", "list"},
};

TEST_CASE(
    "a tap on a row of a game list chooses it and a second one picks it") {
  for (const Case &at : Lists) {
    CAPTURE(at.document);
    TapScreen list{at};
    list.set("list", std::string{"items"});
    list.draw();
    CHECK(list.tap("row-2") == Actions{"down"});
    CHECK(list.tap("row-0") == Actions{"up"});
    CHECK(list.tap("row-1") == Actions{"confirm"});
    list.set("total", 2.0);
    CHECK(list.tap("row-2").empty());
    list.set("phase", std::string{"greeting"});
    list.set("total", 9.0);
    CHECK(list.tap("row-2").empty());
  }
}

TEST_CASE("the wheel turns a game list a row at a time") {
  TapScreen list{{"discard_menu", "discard", "discard_action", "list"}};
  list.set("cursor", 4.0);
  list.draw();
  CHECK(list.wheel("row-2", -1.0F) == Actions{"down", "down"});
  // The game has not answered yet: the cursor is on its way to the edge.
  CHECK(list.wheel("row-2", -1.0F) == Actions{"down"});
  CHECK(list.wheel("row-2", 1.0F) == Actions{"up"});
  list.set("top", 3.0);
  list.set("cursor", 1.0);
  CHECK(list.wheel("row-2", 1.0F) == Actions{"up", "up"});
}

TEST_CASE("a finger drags a game list and picks nothing when it lets go") {
  TapScreen list{{"discard_menu", "discard", "discard_action", "list"}};
  list.set("cursor", 5.0);
  list.draw();
  CHECK(list.drag("row-4", -108.0F) == Actions{"down", "down"});
  list.set("top", 3.0);
  list.set("cursor", 0.0);
  CHECK(list.drag("row-1", 54.0F) == Actions{"up"});
  list.set("cursor", 5.0);
  CHECK(list.drag("row-4", -108.0F).empty());
}

TEST_CASE("a tap on an answer of a game menu picks it") {
  TapScreen bird{{"bird_transport", "bird", "bird_action", "choice"}};
  bird.set("line_key", std::string{"common.yes"});
  bird.set("choice", 0.0);
  bird.draw();
  CHECK(bird.tap("talk-0") == Actions{"confirm"});
}

TEST_CASE("a tap on a game menu's yes or no picks it") {
  TapScreen discard{{"discard_menu", "discard", "discard_action", "confirm"}};
  discard.draw();
  CHECK(discard.tap("yes") == Actions{"left", "confirm"});
  CHECK(discard.tap("no") == Actions{"right", "confirm"});
}

TEST_CASE("the item keeper's two windows answer to a tap") {
  TapScreen keeper{
      {"item_keeper", "item_keeper", "item_keeper_action", "windows"}};
  keeper.set("side", 0.0);
  for (const std::string side : {"kept", "bag"}) {
    keeper.set(side + ".total", 9.0);
    keeper.set(side + ".top", 0.0);
    keeper.set(side + ".cursor", 0.0);
  }
  keeper.draw();
  CHECK(keeper.tap("kept-row-2") == Actions{"down", "down"});
  CHECK(keeper.tap("bag-row-0") == Actions{"right"});
  CHECK(keeper.tap("bag-row-1") == Actions{"right", "down"});
  CHECK(keeper.tap("kept-row-0").empty());
}

TEST_CASE(
    "the buttons beside an amount box show for a finger and move the amount") {
  constexpr std::array Boxes{
      Case{"trade_menu", "trade", "trade_action", "amount"},
      Case{"merit_shop", "merit_shop", "merit_shop_action", "item_amount"},
      Case{"card_shop", "card_shop", "card_shop_action", "packs"},
  };
  for (const Case &at : Boxes) {
    CAPTURE(at.document);
    TapScreen box{at};
    box.draw();
    CHECK_FALSE(box.screen().ui->elementShown(at.document, "amount-more"));
    CHECK(box.wheel("amount-value", 1.0F) == Actions{"right"});
    box.screen().input.handle(platform::GamepadConnected{
        .id = 1, .family = platform::GamepadFamily::Touch, .name = "touch"});
    box.screen().frames(2);
    CHECK(box.tap("amount-more") == Actions{"right"});
    CHECK(box.tap("amount-less") == Actions{"left"});
  }
}

TEST_CASE("the wheel moves a card's amount by one") {
  TapScreen cards{{"card_shop", "card_shop", "card_shop_action", "amount"}};
  cards.draw();
  CHECK(cards.wheel("amount-value", 1.0F) == Actions{"up"});
}

TEST_CASE(
    "the tournament calendar answers to a tap on a day and on an answer") {
  TapScreen cups{{"tournament_schedule", "tournament_schedule",
                  "tournament_schedule_action", "schedule"}};
  cups.set("column", 1.0);
  cups.set("row", 1.0);
  cups.draw();
  CHECK(cups.tap("cell-3-0") == Actions{"right", "right", "up"});
  CHECK(cups.tap("cell-1-1") == Actions{"confirm"});
  cups.set("phase", std::string{"choice"});
  cups.set("talk.rows", 3.0);
  cups.set("talk_cursor", 1.0);
  cups.draw();
  CHECK(cups.tap("talk-2") == Actions{"down", "confirm"});
  CHECK(cups.tap("talk-0").empty());
}

} // namespace
} // namespace dwe::ui
