local current_scroller_value = 0
local confirm_tracker = 0
local function background()
end
local function run(event)
    lcd.clear()
    lcd.drawText(1,5, "Servo Controller", MENU_TITLE)

    lcd.drawText(1,25, "Angle:")
    if event == EVT_ROT_RIGHT then
        current_scroller_value = current_scroller_value + 1
    elseif event == EVT_ROT_LEFT then
        current_scroller_value = current_scroller_value - 1
        end
    current_scroller_value = math.max(0, math.min(180, current_scroller_value))
    lcd.drawNumber(55, 25,current_scroller_value,DEFAULT)
    local sub_id_high = 0x02
    local sub_id_low = 0x00
    local b1 = (current_scroller_value >> 24) & 0xFF
    local b2 = (current_scroller_value >> 16) & 0xFF
    local b3 = (current_scroller_value >> 8) & 0xFF
    local b4 = current_scroller_value & 0xFF
    if event == EVT_ENTER_BREAK then
        crossfireTelemetryPush(0x50, {sub_id_high, sub_id_low, b1, b2, b3, b4})
        confirm_tracker = getTime() + 200
    end

    if getTime() < confirm_tracker then
        lcd.drawText(1, 35, "Sent!", Inverse)
    end
end
return {background=background, run=run}