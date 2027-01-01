#include <Ui.hpp>

#include <doctest/doctest.h>

#include <algorithm>
#include <format>
#include <string>
#include <string_view>
#include <vector>

#include "LabelFitFixture.hpp"

namespace dwe::ui::labelfit {

namespace {

constexpr std::string_view Document = "story_textbox";

// A page of the speech box with that many rows, as the game publishes it (story_textbox.cpp).
void publishRows(Ui& ui, int rows) {
  ui.setSetting("story_textbox.open", true);
  ui.setSetting("story_textbox.kind", std::string{"speech"});
  ui.setSetting("story_textbox.opening", 1.0);
  ui.setSetting("story_textbox.cursor_row", -1.0);
  ui.setSetting("story_textbox.cursor_columns", -1.0);
  ui.setSetting("story_textbox.row_count", static_cast<double>(rows));
  for (int row = 0; row < rows; ++row) {
    ui.setSetting(std::format("story_textbox.row.{}.runs", row), 1.0);
    ui.setSetting(std::format("story_textbox.row.{}.run.0.text", row), std::format("Line {}", row));
    ui.setSetting(std::format("story_textbox.row.{}.run.0.color", row), 1.0);
  }
  ui.setSetting("story_textbox.revision", static_cast<double>(rows));
}

// A speaker's name over three lines, the last one as long as the longest of the translations.
void publishLongLastLine(Ui& ui, bool waiting, double revision) {
  publishRows(ui, 4);
  ui.setSetting("story_textbox.row.3.run.0.text",
                std::string{"lo que queda del viejo camino hasta la montaña"});
  ui.setSetting("story_textbox.prompt", waiting);
  ui.setSetting("story_textbox.revision", revision);
}

float endOfLastLine(Ui& ui) {
  const auto run = ui.elementDrawnRect(Document, "row-3-run-0");
  REQUIRE(run.has_value());
  CHECK(run->right > run->left);
  return run->right;
}

float leftOf(const std::vector<UiInspection::Rect>& rects) {
  return std::ranges::min(rects, {}, &UiInspection::Rect::left).left;
}

} // namespace

TEST_CASE("the line beside the waiting button ends before it in every skin") {
  for (const std::string_view language : {"es", "de"}) {
    const auto screen = screenIn(Document, language);
    auto& ui = *screen->ui;
    for (const std::string_view skin : Skins) {
      CAPTURE(language);
      CAPTURE(skin);
      screen->skin(skin);
      publishLongLastLine(ui, false, 1.0);
      ui.show(Document, true);
      screen->frames(5);
      const float before = endOfLastLine(ui);
      CHECK(ui.drawnRectsOf(Document, "prompt").empty());
      publishLongLastLine(ui, true, 2.0);
      screen->frames(5);
      const auto button = ui.drawnRectsOf(Document, "prompt");
      REQUIRE_FALSE(button.empty());
      CHECK(endOfLastLine(ui) <= leftOf(button));
      CHECK(endOfLastLine(ui) == doctest::Approx(before).epsilon(0.002));
      ui.hide(Document);
      screen->frames(1);
    }
  }
}

TEST_CASE("the last line under a speaker's name stays inside the speech box in every skin") {
  Screen screen{Document, "en", [](assets::MemoryFileSystem&) {}};
  auto& ui = *screen.ui;
  for (const std::string_view skin : Skins) {
    screen.skin(skin);
    for (const int rows : {4, 5}) {
      CAPTURE(skin);
      CAPTURE(rows);
      publishRows(ui, rows);
      ui.show(Document, true);
      screen.frames(5);
      const auto box = ui.elementRect(Document, "box");
      const auto last = ui.elementRect(Document, std::format("row-{}", rows - 1));
      REQUIRE(box.has_value());
      REQUIRE(last.has_value());
      CHECK(last->bottom - last->top > 20.0F);
      CHECK(last->bottom <= box->bottom);
      ui.hide(Document);
      screen.frames(1);
    }
  }
}

} // namespace dwe::ui::labelfit
