-- /SCRIPTS/TELEMETRY/cc_logger.lua
local log_file = nil
local last_status = "Ready"

-- Counters to track if sub-IDs are arriving
local counts = {
    [0x0001] = 0, -- Temp
    [0x0002] = 0, -- CPU
    [0x0003] = 0  -- RAM
}
local unknown_counts = 0
local last_sub_id = 0
local last_val = 0.0

local function init()
    -- Create or append to a log file on the SD card
    -- Make sure a folder named "LOGS" exists on your SD card root!
    log_file = io.open("/LOGS/crsf_0x80.txt", "a")
    if log_file then
        io.write(log_file, "\n--- NEW SESSION START ---\n")
        io.close(log_file)
        last_status = "Log file initialized"
    else
        last_status = "Error opening file"
    end
end

local function background()
    for _ = 1, 15 do
        local command, data = crossfireTelemetryPop()
        if not command then break end
        
        -- Process our targeted 0x80 frame
        if command == 0x80 and data ~= nil and #data >= 7 then
            -- Extract sub_type using the shifted indexing layout (data[2] and data[3])
            local sub_type = (data[2] << 8) | data[3]
            last_sub_id = sub_type

            -- Extract float bytes (data[4] through data[7])
            local b1, b2, b3, b4 = data[4], data[5], data[6], data[7]
            local sign = (b1 & 0x80) == 0x80 and -1 or 1
            local exponent = ((b1 & 0x7F) << 1) | ((b2 & 0x80) >> 7)
            local mantissa = ((b2 & 0x7F) << 16) | (b3 << 8) | b4
            
            local parsed_float = 0.0
            if exponent > 0 and exponent < 255 then
                parsed_float = sign * (1 + mantissa / 8388608) * math.pow(2, exponent - 127)
            end
            last_val = parsed_float

            -- Increment the correct tracking counters
            if counts[sub_type] ~= nil then
                counts[sub_type] = counts[sub_type] + 1
                last_status = string.format("Caught sub: 0x%04X", sub_type)
            else
                unknown_counts = unknown_counts + 1
                last_status = string.format("Unknown sub: 0x%04X", sub_type)
            end

            -- Append entry to the physical SD card text file
            log_file = io.open("/LOGS/crsf_0x80.txt", "a")
            if log_file then
                local timestamp = getTime() -- System runtime clock ticks
                local log_line = string.format("[%d] SubID: 0x%04X, Val: %.2f | RawBytes: %02X %02X %02X %02X\n", 
                                               timestamp, sub_type, parsed_float, b1, b2, b3, b4)
                io.write(log_file, log_line)
                io.close(log_file)
            end
        end
    end
end

local function run(event)
    background()
    lcd.clear()
    
    lcd.drawText(0, 5, "CRSF SUB-ID ANALYSIS LOG", Inverse)
    lcd.drawText(0, 16, "Status: " .. last_status, DEFAULT)
    
    -- Display running arrival counters
    lcd.drawText(0, 28, string.format("Temp (0x0001) Packets: %d", counts[0x0001]), DEFAULT)
    lcd.drawText(0, 37, string.format("CPU  (0x0002) Packets: %d", counts[0x0002]), DEFAULT)
    lcd.drawText(0, 46, string.format("RAM  (0x0003) Packets: %d", counts[0x0003]), DEFAULT)
    lcd.drawText(0, 55, string.format("Bad/Other Sub Packets: %d", unknown_counts), DEFAULT)
    
    -- Show what just hit the buffer right now
    lcd.drawText(0, 68, string.format("Last: 0x%04X -> %.1f", last_sub_id, last_val), DEFAULT)
end

return { init=init, background=background, run=run }