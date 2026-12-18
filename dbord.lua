local sensor_temp = 0.0
local sensor_cpu = 0.0
local sensor_ram = 0.0

-- Counters
local total_frames = 0
local temp_frames = 0
local cpu_frames = 0
local ram_frames = 0
--local frame_counter = 0

-- Time of last received frame
local last_frame_time = 0
--local datetime = getDateTime()

local function parse_float(b1, b2, b3, b4)
    local sign = (b1 & 0x80) ~= 0 and -1 or 1

    local exponent =
        ((b1 & 0x7F) << 1) |
        ((b2 & 0x80) >> 7)

    local mantissa =
        ((b2 & 0x7F) << 16) |
        ((b3 << 8) | b4)

    if exponent == 0 or exponent == 255 then
        return 0.0
    end

    return sign *
        (1 + mantissa / 8388608) *
        math.pow(2, exponent - 127)
end

local function background()
    --datetime = getDateTime()
    while true do
        local command, data = crossfireTelemetryPop()
        if command == nil or data == nil then
            break
        else
            frame_counter =frame_counter+1
        end
        

        if command == 0x80 and data ~= nil and #data >= 6 then

            local sub_type =
                (data[1] << 8) | data[2]

            local value = parse_float(data[3],data[4],data[5],data[6])

            if sub_type == 0x0001 then
                sensor_temp = value
                temp_frames = temp_frames + 1
                total_frames = total_frames + 1
                last_frame_time = getTime()

            elseif sub_type == 0x0002 then
                sensor_cpu = value
                cpu_frames = cpu_frames + 1
                total_frames = total_frames + 1
                last_frame_time = getTime()

            elseif sub_type == 0x0003 then
                sensor_ram = value
                ram_frames = ram_frames + 1
                total_frames = total_frames + 1
                last_frame_time = getTime()
            end
        end
    end
end

local function run(event)
    lcd.clear()

    --lcd.drawText(1, 3, string.format(
    "%02d.%02d.%02d %02d:%02d:%02d",
    datetime.day, datetime.mon, datetime.year % 100,
    datetime.hour, datetime.min, datetime.sec
), MENU_TITLE)

    lcd.drawText(1, 16,
        string.format("T: %.1f C  num: %d", sensor_temp ,temp_frames),
        DEFAULT)

    lcd.drawText(1, 28,
        string.format("CPU: %.1f %% num: %d", sensor_cpu,cpu_frames),
        DEFAULT)

    lcd.drawText(1, 40,
        string.format("RAM: %.1f %% num: %d", sensor_ram, ram_frames),
        DEFAULT)

    -- Total frames received
    lcd.drawText(1, 54, "RX:", DEFAULT)
    lcd.drawNumber(23, 54, total_frames, DEFAULT)

    -- Time since last frame
    local age = 0

    if last_frame_time > 0 then
        age = math.floor((getTime() - last_frame_time) / 100)
    end

    lcd.drawText(60, 54, "AGE:", DEFAULT)
    lcd.drawNumber(85, 54, age, DEFAULT)
end

return {
    background = background,
    run = run
}