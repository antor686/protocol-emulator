"""Linux spidev host helper for the protocol-emulator SPI command interface."""

import argparse
import time

try:
    import spidev
except ImportError:  # Allows importing assembler helpers without spidev installed.
    spidev = None

from assembler import packet

WRITE_REG = 0x01
READ_REG = 0x02
WRITE_IMEM = 0x03
READ_IMEM = 0x04
WRITE_FIFO = 0x05
READ_FIFO = 0x06
CONTROL = 0x07
STATUS = 0x08


class ProtocolEmulatorHost:
    def __init__(self, bus=0, device=0, speed_hz=7_500_000):
        if spidev is None:
            raise RuntimeError("Install python3-spidev to use the SPI host loader")
        self.spi = spidev.SpiDev()
        self.spi.open(bus, device)
        self.spi.mode = 0
        self.spi.max_speed_hz = speed_hz
        self.spi.bits_per_word = 8

    def close(self):
        self.spi.close()

    def write_words(self, command, address, words):
        self.spi.xfer2(list(packet(command, address, words)))

    def read_word(self, command, address):
        # The RTL returns one 32-bit word after the 3-byte header.
        rx = self.spi.xfer2([command, address, 1, 0, 0, 0, 0])
        return int.from_bytes(bytes(rx[-4:]), "big")

    def load_program(self, start_address, words):
        self.write_words(WRITE_IMEM, start_address, words)

    def start_engine(self, engine=0, pc=0):
        if engine != 0:
            raise ValueError("the reduced bring-up build has only engine 0")
        self.write_words(WRITE_REG, 0x12, [pc])
        self.write_words(CONTROL, 0, [1])

    def stop_engine(self, engine=0):
        if engine != 0:
            raise ValueError("the reduced bring-up build has only engine 0")
        self.write_words(CONTROL, 0, [2])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--bus", type=int, default=0)
    parser.add_argument("--device", type=int, default=0)
    parser.add_argument("--speed", type=int, default=7_500_000)
    parser.add_argument("--status", action="store_true")
    args = parser.parse_args()
    host = ProtocolEmulatorHost(args.bus, args.device, args.speed)
    try:
        if args.status:
            print(f"status=0x{host.read_word(STATUS, 0):08x}")
    finally:
        host.close()


if __name__ == "__main__":
    main()
