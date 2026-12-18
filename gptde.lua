local count = 0

local b1 = 0
local b2 = 0
local b3 = 0
local b4 = 0
local b5 = 0
local b6 = 0

local function background()
    local command, data = crossfireTelemetryPop()

    if command == 0x80 and data ~= nil then
        count = count + 1

        b1 = data[1] or 0
        b2 = data[2] or 0
        b3 = data[3] or 0
        b4 = data[4] or 0
        b5 = data[5] or 0
        b6 = data[6] or 0
    end
end

local function run(event)
    lcd.clear()

    lcd.drawText(1, 5, "CRSF DATA", MENU_TITLE)

    lcd.drawText(1, 20, "1:", DEFAULT)
    lcd.drawNumber(20, 20, b1, DEFAULT)

    lcd.drawText(65, 20, "2:", DEFAULT)
    lcd.drawNumber(84, 20, b2, DEFAULT)

    lcd.drawText(1, 32, "3:", DEFAULT)
    lcd.drawNumber(20, 32, b3, DEFAULT)

    lcd.drawText(65, 32, "4:", DEFAULT)
    lcd.drawNumber(84, 32, b4, DEFAULT)

    lcd.drawText(1, 44, "5:", DEFAULT)
    lcd.drawNumber(20, 44, b5, DEFAULT)

    lcd.drawText(65, 44, "6:", DEFAULT)
    lcd.drawNumber(84, 44, b6, DEFAULT)

    lcd.drawText(1, 56, "CNT:", DEFAULT)
    lcd.drawNumber(35, 56, count, DEFAULT)
end

return {
    background = background,
    run = run
}