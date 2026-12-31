-- A picture of a living table's atlas on an element of the document: which part of which sheet it
-- shows and where it is drawn. The numbers of a row are pixels of the 1920x1080 picture:

living_pieces = {}

local Dp = 1280 / 1920
local OpacitySteps = 64

-- A step too small to be seen is not worth writing.
local function fine(value, steps)
  return math.floor(value * steps + 0.5) / steps
end

-- The part of the atlas goes as a share of what is left over: it holds at any size of the window.
local function share(corner, size, whole)
  return string.format("%.5f%%", whole > size and 100 * corner / (whole - size) or 0)
end

local function picture(scene, sheet)
  return string.format("%s_%d.webp?downscale=smooth", scene.path, sheet)
end

-- Shows the empty corner of a sheet, only to have it loaded.
function living_pieces.show_sheet(element, scene, sheet)
  element:set_property("decorator", "image(" .. picture(scene, sheet) .. " none scale-none 0% 0%)")
end

function living_pieces.dress(element, scene, row)
  local _, x, y, width, height, _, _, turn_x, turn_y, number = table.unpack(row)
  local scale = row.scale or 1
  element:set_property("width", width .. "dp")
  element:set_property("height", height .. "dp")
  element:set_property(
    "transform-origin",
    string.format("%.2fdp %.2fdp", turn_x * scale, turn_y * scale)
  )
  if row.texture then
    element:set_property("decorator", "image(/" .. row.texture .. " fill)")
    return
  end
  local sheet = scene.sheets[number]
  element:set_property(
    "decorator",
    string.format(
      "image(%s none scale-none %s %s)",
      picture(scene, number),
      share(x, width, sheet[1]),
      share(y, height, sheet[2])
    )
  )
end

-- Draws it moved by x and y (dp) from its place, turned about its turning point, `wide` and `high`
-- times its size, leant and as strong as `opacity`. Only what changed is written.
function living_pieces.put(piece, to)
  local steps = math.floor(math.max(0, math.min(1, to.opacity or 1)) * OpacitySteps + 0.5)
  local hidden = steps == 0
  if hidden ~= piece.hidden then
    piece.hidden = hidden
    piece.element:set_class("none", hidden)
  end
  if hidden then
    return
  end
  if steps ~= piece.steps then
    piece.steps = steps
    piece.element:set_property("opacity", string.format("%.3f", steps / OpacitySteps))
  end
  local row = piece.row
  local scale = row.scale or 1
  local size = Dp / scale
  local x = fine(piece.x + (to.x or 0) - row[8] * scale, 20)
  local y = fine(piece.y + (to.y or 0) - row[9] * scale, 20)
  local angle, lean = fine(to.angle or 0, 20), fine(to.lean or 0, 20)
  local wide, high = fine(size * (to.wide or 1), 1000), fine(size * (to.high or 1), 1000)
  if
    x == piece.at_x
    and y == piece.at_y
    and angle == piece.angle
    and lean == piece.lean
    and wide == piece.wide
    and high == piece.high
  then
    return
  end
  piece.at_x, piece.at_y, piece.angle, piece.lean, piece.wide, piece.high =
    x, y, angle, lean, wide, high
  piece.element:set_property(
    "transform",
    string.format(
      "translate(%.2fdp, %.2fdp) rotate(%.2fdeg) skewX(%.2fdeg) scale(%.4f, %.4f) rotate(%.2fdeg)",
      x,
      y,
      angle,
      lean,
      wide,
      high,
      to.first or 0
    )
  )
end
