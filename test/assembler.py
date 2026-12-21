"""Assembler helpers for the 32-bit Protocol Emulator ISA."""

OPCODES = {
    "NOP": 0x00, "MOVI": 0x01, "MOV": 0x02, "ADD": 0x03,
    "SUB": 0x04, "AND": 0x05, "OR": 0x06, "XOR": 0x07,
    "SHL": 0x08, "SHR": 0x09, "JMP": 0x0A, "JZ": 0x0B,
    "JNZ": 0x0C, "IN": 0x0D, "OUT": 0x0E, "OE": 0x0F,
    "WAIT": 0x10, "DELAY": 0x11, "DEC": 0x12, "PUSH": 0x13,
    "PULL": 0x14, "IRQ": 0x15, "HALT": 0x16, "LOAD": 0x17,
    "STORE": 0x18,
}


def encode(op, a=0, b=0, c=0, imm=0):
    """Encode one instruction; immediate is a signed 17-bit field."""
    op = OPCODES[op.upper()] if isinstance(op, str) else int(op)
    for name, value, limit in (("opcode", op, 0x3F), ("A", a, 7),
                               ("B", b, 7), ("C", c, 7)):
        if not 0 <= int(value) <= limit:
            raise ValueError(f"{name} out of range: {value}")
    if not -(1 << 16) <= int(imm) < (1 << 16):
        raise ValueError("immediate must fit signed 17-bit range")
    return ((op & 0x3F) << 26) | ((a & 7) << 23) | ((b & 7) << 20) | ((c & 7) << 17) | (imm & 0x1FFFF)


def words_to_bytes(words):
    """Return little-endian payload bytes for a sequence of 32-bit words."""
    return b"".join(int(word & 0xFFFFFFFF).to_bytes(4, "little") for word in words)


def packet(command, address, words=()):
    """Build command/address/word-count plus little-endian word payload."""
    payload = words_to_bytes(words)
    if not 0 <= command <= 0xFF or not 0 <= address <= 0xFF:
        raise ValueError("command and address must be bytes")
    if len(words) > 0xFF:
        raise ValueError("packet contains too many words")
    return bytes((command, address, len(words))) + payload
