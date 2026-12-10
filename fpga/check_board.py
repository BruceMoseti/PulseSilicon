"""Check a programmed iCEBreaker over a 115200 8N1 serial port."""

import argparse

from verification.vectors import probes


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("port")
    args = parser.parse_args()

    import serial

    with serial.Serial(args.port, 115200, timeout=2, write_timeout=2) as port:
        input("Press and release the board's reset button, then press Enter: ")
        port.reset_input_buffer()
        for index, (request, expected) in enumerate(probes(count=256)):
            port.write(request.to_bytes(4, "little"))
            reply = port.read(6)
            if reply != expected.to_bytes(6, "little"):
                raise SystemExit(f"request {index}: expected {expected:012x} (word), got {reply.hex()} (wire)")
    print("256 board replies matched the software reference")


if __name__ == "__main__":
    main()
