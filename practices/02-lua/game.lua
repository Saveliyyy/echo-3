-- Beacon: catch six radio capsules before losing three.
local x, y, target, points, lives, tick
local function reset()
    x, y, target, points, lives, tick = 160, 14, 108, 0, 3, 0
end
reset()

local function update(axis)
    if lives == 0 or points == 6 then return end
    tick = tick + 1
    x = math.min(301, math.max(19, x + axis * 3))
    y = y + 1 + points // 3
    if y >= 151 then
        if math.abs(target-x) <= 21 then points = points+1 else lives = lives-1 end
        target, y = math.random(17, 303), 14
    end
end

function frame(axis, restart)
    if restart then reset() end
    update(axis)
    rect(0,0,320,192,0x0b1930)
    for i=1,55 do rect(i*47%320, 23+i*i%97, 1, 1, 0x6091a9) end
    for i=0,79 do
        local h = math.floor(13 + 8*math.sin(i/5) + 6*math.cos(i/3))
        rect(4*i,144-h,4,h,0x234562)
        rect(4*i,144-h,4,3,0x6399b6)
    end
    rect(0,144,320,48,0x17475b)
    for i=1,23 do rect((i*41+tick//3)%320,148+i*i%42,12,1,0x348b98) end
    for i=1,6 do rect(i*15-5,8,11,5,i<=points and 0xffc867 or 0x39556c) end
    for i=1,lives do rect(318-12*i,8,7,5,0xff7662) end
    rect(x-18,157,36,6,0x56e5d7)
    rect(x-14,163,28,4,0x1d8e98)
    rect(x-7,150,14,7,0xf0f0d7)
    rect(x,145,2,5,0xff9461)
    if points == 6 or lives == 0 then
        rect(0,81,320,28,points==6 and 0x36ba91 or 0xd35454)
        for i=1,points do rect(94+i*18,91,9,9,0xffec9c) end
    else
        rect(target-1,y-9,2,10,0xa9704a)
        rect(target-4,y,8,8,0xffbd4a)
        rect(target-2,y+2,4,4,0xfffdd6)
    end
end

function check()
    assert(x == 130 and tick == 16)
    reset()
    for i=1,1000 do update((target > x and 1) or (target < x and -1) or 0) end
    assert(points == 6 and lives == 3)
    reset()
    for i=1,450 do update(target > 160 and -1 or 1) end
    assert(lives == 0)
    frame(0, true)
    assert(lives == 3 and points == 0)
end
