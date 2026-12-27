-- What a movement sounds like: the game plays the card sound of that name (card_sound) when its
-- moment comes. One that is still waiting when everything lands at once is left out.

card_sounds = {}

local asked = 0

local function send(name)
  if commands.CardSound then
    ui.send(commands.CardSound, name)
  end
end

-- The game reads the sounds before the first card moves.
function card_sounds.open()
  send("")
end

function card_sounds.play(name, at)
  if timeline.off() then
    return
  end
  asked = asked + 1
  timeline.add({
    key = "#sound-" .. asked,
    at = at or 0,
    seconds = 0,
    passes = true,
    step = function() end,
    done = function()
      send(name)
    end,
  })
end
