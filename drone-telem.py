import crc_calc as crc
import serial
import struct
import time
import RPi.GPIO as GPIO
import os
##from datetime import datetime
def send_crsf_data(serial_port, payload,subtype_id,frame_type=0x80):
    device_addr = 0xC8 #Adresse zur seriellen übertragung. 
    payload_bytes = struct.pack('>f', payload)
    id_bytes = struct.pack('>H', subtype_id)
    full_payload = id_bytes + payload_bytes
    length = len(full_payload) + 2

    packet_body = bytes([frame_type]) + full_payload
    crc_val = crc.crsf_crc8(packet_body)

    packet = bytes([device_addr, length]) + packet_body + bytes([crc_val])

    print("TX:", packet.hex(" ").upper())

    serial_port.write(packet)

#Liest linux cpu temperatur aus /thermal/thermal_zone
def get_cpu_temp():
    try:
        with open("/sys/class/thermal/thermal_zone0/temp", "r") as cpu_file:
           return float(cpu_file.read()) /1000 # Linux speichert CPU Temp in milicelsius
    except:
        return 0.0
#Liest Ram usage aus /proc/meminfo
def get_ram_usage():
    try:
        with open("/proc/meminfo", "r") as ram_file: 
            lines = ram_file.readlines()
        ram_total = int(lines[0].split()[1])
        ram_available = int(lines[2].split()[1])
        ram_used = ram_total - ram_available
        return (ram_used/ram_total) * 100.0
    except:
        return 0.0
#Liest CPU auslastung in der letzten 1 minute, Pi Zero verwendet 4 Kern Prozessor werte kommen von 0 - 4.0, 4.0 = 100 auslastung
def get_cpu_usage():
    try:
        load1, _, _ = os.getloadavg()
        cpu_pct = (load1 / 4.0) * 100 # geteilt durch 4 weil 4 kern prozessor, 
        return cpu_pct
    except:
        return 0.0
    
def set_angle(angle, servo):
    duty_cycle = (angle/180) * 10 + 2.5
    servo.ChangeDutyCycle(duty_cycle)
    print(f"Dutycycle: {duty_cycle}")

def parse_crsf(port):
    buffer = port.in_waiting
    if buffer > 0:
        frame_buffer.extend(port.read(buffer))
    while True:            
            header_index = frame_buffer.find(0xC8)
            if header_index == -1:
                frame_buffer.clear()
                return None,None
            
            if header_index > 0:
                del frame_buffer[:header_index]
            if len(frame_buffer) < 2:
                return None,None
            
            length = frame_buffer[1]

            if length < 2 or length > 62:
                del frame_buffer[0]
                continue
            frame_size = length + 2

            if len(frame_buffer) < frame_size:
                return None,None
            packet_body = bytes(frame_buffer[2:frame_size - 1])
            recieved_crc = frame_buffer[frame_size - 1]

            del frame_buffer[:frame_size]

            if recieved_crc != crc.crsf_crc8(packet_body):
                continue

            frame_type = packet_body[0]

            if frame_type == 0x50 and len(packet_body) >= 7:
                subtype_id = struct.unpack('>H', packet_body[1:3])[0]
                payload = packet_body[3:7]
                payload_val = struct.unpack('>i', payload)[0]
                return subtype_id, payload_val


#GPIO numbering mode
GPIO.setmode(GPIO.BOARD)
#Pin 12 als output
GPIO.setup(12,GPIO.OUT)
servo1=GPIO.PWM(12,50) #Pin 12 out, 50hz
servo1.start(0)
last_send_time = 0
send_interval = 1.0
frame_buffer = bytearray()
packet_counter = 0

try:
    port = serial.Serial('/dev/serial0', baudrate=420000, timeout=0.01)
    while True:
        #Eingehende CRSF-Frame verarbeiten
        sub_id, val = parse_crsf(port)
        if sub_id == 0x0200:
            print(f'EdgeTX Val: {val}')
            set_angle(val, servo1)

        current_time = time.monotonic()
        if current_time - last_send_time >= send_interval:
            ##timestamp = datetime.now().strftime("%d.%m.%Y %H:%M:%S")
            cpu_temp = get_cpu_temp()
            cpu_usage = get_cpu_usage()
            ram_usage = get_ram_usage()
            print("Sending Data to RX")                
            send_crsf_data(port, cpu_temp, 0x0001)
            print(f'Sent Temp:{cpu_temp}')
            send_crsf_data(port, cpu_usage, 0x0002)
            print(f'Sent CPU Usage:{cpu_usage}')
            send_crsf_data(port, ram_usage, 0x0003)
            print(f'Sent RAM Usage:{ram_usage}')
            packet_counter += 1
            ##print(f'Sent# : {packet_counter}')
            ##print(f'[{timestamp}]')
            last_send_time = time.monotonic()


except KeyboardInterrupt:
    print('exiting')
finally:
    servo1.stop()
    GPIO.cleanup()
    if 'port' in locals() and port.is_open:
        port.close()