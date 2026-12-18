local frames = 0
function frame()
    rect(0, 0, 320, 192, 0xffffff)
    rect(88, 24, 144, 144, 0x000000)
    frames = frames + 1
end
function check() assert(frames == 16) end
