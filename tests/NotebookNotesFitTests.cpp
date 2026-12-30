#include <Ui.hpp>

#include <doctest/doctest.h>

#include <format>
#include <string>
#include <string_view>

#include "LabelFitFixture.hpp"

namespace dwe::ui::labelfit {

namespace {

constexpr std::string_view NotebookScreen = "notebook";
constexpr int TicksInSlowFrame = 12;
// Where the paper of the three designs ends, as a share of the page's height.
constexpr float PaperEnd = 0.93F;

void openWithNewNote(Ui& ui) {
  ui.setSetting("notebook.goals", 1.0);
  ui.setSetting("notebook.goal", 1.0);
  ui.setSetting("notebook.entries", 1.0);
  ui.setSetting("notebook.entry.1.level", 3.0);
  ui.setSetting("notebook.entry.1.seen", 2.0);
  for (int note = 1; note <= 3; ++note) {
    ui.setSetting(std::format("notebook.entry.1.note.{}", note),
                  std::format("notes.hint.{:04}", note));
  }
  ui.setSetting("notebook.revision", 1.0);
}

void slowFrames(Screen& screen, int count) {
  for (int frame = 0; frame < count; ++frame) {
    for (int tick = 0; tick < TicksInSlowFrame; ++tick) {
      screen.ui->tick(screen.input, Screen::FrameSeconds);
      screen.input.endTick();
    }
    screen.ui->update();
  }
}

} // namespace

TEST_CASE("a note written on a slow machine ends inside the paper in every skin and design") {
  const std::string note = "Go down to the cave at night, talk to whoever sleeps there and bring "
                           "back what was lost in the lake before the sun comes out again.";
  Screen screen{NotebookScreen, "en", [&](assets::MemoryFileSystem& memory) {
                  std::string table;
                  for (int row = 1; row <= 3; ++row) {
                    table += std::format("hint.{:04}: \"{}\"\n", row, note);
                  }
                  memory.addFile("packs/base/text/en/notes.yaml", table);
                }};
  Ui& ui = *screen.ui;
  ui.resize(1280, 720);
  openWithNewNote(ui);
  for (const std::string_view skin : Skins) {
    for (const std::string_view design : {"book", "board", "map"}) {
      CAPTURE(skin);
      CAPTURE(design);
      screen.skin(skin);
      ui.setSetting("notebook_style", std::string{design});
      ui.show(NotebookScreen, true);
      slowFrames(screen, 160);
      const auto page = ui.elementRect(NotebookScreen, "page");
      const auto words = ui.elementRect(NotebookScreen, "words-3");
      REQUIRE(page.has_value());
      REQUIRE(words.has_value());
      CHECK(ui.elementText(NotebookScreen, "words-3") == note);
      CHECK(words->bottom - words->top > 20.0F);
      CHECK(words->bottom <= page->top + (page->bottom - page->top) * PaperEnd);
      ui.hide(NotebookScreen);
      screen.frames(1);
    }
  }
}

} // namespace dwe::ui::labelfit
