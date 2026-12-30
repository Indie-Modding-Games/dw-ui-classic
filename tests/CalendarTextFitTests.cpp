#include <Ui.hpp>

#include <doctest/doctest.h>

#include <string_view>

#include "LabelFitFixture.hpp"

namespace dwe::ui::labelfit {

namespace {

constexpr std::string_view CalendarScreen = "calendar";
// The page's pictures are read before its first frame.
constexpr int SlowMachineTicks = 90;
constexpr double LongYear = 123456789012345.0;

float dateWidth(Screen& screen, int ticksBeforeFrame) {
  Ui& ui = *screen.ui;
  ui.show(CalendarScreen, true);
  for (int tick = 0; tick < ticksBeforeFrame; ++tick) {
    ui.tick(screen.input, Screen::FrameSeconds);
    screen.input.endTick();
  }
  screen.frames(10);
  const auto date = ui.elementDrawnRect(CalendarScreen, "date");
  REQUIRE(date.has_value());
  ui.hide(CalendarScreen);
  screen.frames(1);
  return date->right - date->left;
}

} // namespace

TEST_CASE("the calendar's long texts are drawn narrower on a slow machine too") {
  Screen screen{CalendarScreen, "en", [](assets::MemoryFileSystem&) {}};
  screen.ui->resize(1280, 720);
  screen.ui->setSetting("hud.clock.year", LongYear);
  for (const std::string_view skin : Skins) {
    CAPTURE(skin);
    screen.skin(skin);
    const float slow = dateWidth(screen, SlowMachineTicks);
    const float fast = dateWidth(screen, 0);
    CHECK(fast > 100.0F);
    CHECK(slow == doctest::Approx(fast));
  }
}

} // namespace dwe::ui::labelfit
