-- A picture of a living table's atlas on an element of the document: which part of the atlas it
-- shows and where it is drawn. The numbers of a row are pixels of the 1920x1080 picture:

living_pieces = {}

local Dp = 1280 / 1920
local OpacitySteps = 64

-- The part of the atlas goes as a share of what is left over: it holds at any size of the window.
local function share(corner, size, whole)
  return string.format("%.5f%%", whole > size and 100 * corner / (whole - size) or 0)
end

function living_pieces.dress(element, scene, row)
  local _, x, y, width, height, _, _, turn_x, turn_y = table.unpack(row)
  local scale = row.scale or 1
  element:set_property("width", width .. "dp")
  element:set_property("height", height .. "dp")
  element:set_property(
    "transform-origin",
    string.format("%.2fdp %.2fdp", turn_x * scale, turn_y * scale)
  )
  element:set_property(
    "decorator",
    string.format(
      "image(%s?downscale=smooth none scale-none %s %s)",
      scene.path,
      share(x, width, scene.width),
      share(y, height, scene.height)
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
  local transform = string.format(
    "translate(%.2fdp, %.2fdp) rotate(%.2fdeg) skewX(%.2fdeg) scale(%.4f, %.4f) rotate(%.2fdeg)",
    piece.x + (to.x or 0) - row[8] * scale,
    piece.y + (to.y or 0) - row[9] * scale,
    to.angle or 0,
    to.lean or 0,
    size * (to.wide or 1),
    size * (to.high or 1),
    to.first or 0
  )
  if transform ~= piece.transform then
    piece.transform = transform
    piece.element:set_property("transform", transform)
  end
end
