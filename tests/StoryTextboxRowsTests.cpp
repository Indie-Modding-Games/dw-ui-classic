#include <Ui.hpp>

#include <doctest/doctest.h>

#include <format>
#include <string>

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

} // namespace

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
