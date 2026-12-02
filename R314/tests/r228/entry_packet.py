"""Typed Machine fixtures that the structured source grammar cannot express."""
import struct


def encode_packet(records, tags, args=0, ret=1):
    return (struct.pack("<8sIIHHI", b"KRMAC178", 1, len(records), 0, len(records), args)
            + b"".join(struct.pack("<BHHHIB", *r, 0) for r in records)
            + struct.pack("<8sIIB16sH", b"KRMTYP78", 1, len(records), ret,
                          bytes(tags[:args]).ljust(16, b"\0"), len(tags))
            + bytes(tags) + b"\0")


def entry_backedge():
    # The ABI argument is Linux argc. Every loop pass decrements it.
    # A use at record zero must see both its ABI value and its backedge value.
    return encode_packet([
        (8, 0, 0, 0, 4),
        (1, 1, 0, 0, 1),
        (16, 0, 0, 1, 0),
        (7, 0, 0, 0, 0),
        (6, 0, 0, 0, 0),
    ], [1, 1], args=1)


def critical_edges():
    # Two critical incoming edges to record 6, including a taken BRZ edge.
    # The outgoing effectful instructions also expose a wrong-edge copy.
    return encode_packet([
        (43, 0, 0, 0, 0),
        (1, 1, 0, 0, 17),
        (8, 0, 0, 0, 6),
        (1, 1, 0, 0, 31),
        (8, 0, 0, 0, 6),
        (38, 2, 1, 0, 0),
        (6, 1, 0, 0, 0),
    ], [1, 1, 1])
