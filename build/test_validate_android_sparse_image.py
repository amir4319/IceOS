#!/usr/bin/env python3
"""Unit tests for Android sparse image structural validation."""
import os
import struct
import subprocess
import tempfile
import unittest

SCRIPT = os.path.join(os.path.dirname(__file__), "validate_android_sparse_image.py")
MAGIC = 0xED26FF3A
FILE = struct.Struct("<I4H4I")
CHUNK = struct.Struct("<2H2I")
RAW, FILL, DONT_CARE, CRC32 = 0xCAC1, 0xCAC2, 0xCAC3, 0xCAC4


def make_image(chunks, total_blocks=2, block_size=4, file_header_size=28, chunk_header_size=12):
    header = FILE.pack(MAGIC, 1, 0, file_header_size, chunk_header_size,
                       block_size, total_blocks, len(chunks), 0)
    header += b"F" * (file_header_size - len(header))
    body = bytearray()
    for kind, blocks, payload in chunks:
        total_size = chunk_header_size + len(payload)
        body += CHUNK.pack(kind, 0, blocks, total_size)
        body += b"H" * (chunk_header_size - CHUNK.size)
        body += payload
    return header + body


class SparseImageValidatorTests(unittest.TestCase):
    def run_image(self, data):
        with tempfile.NamedTemporaryFile() as image:
            image.write(data)
            image.flush()
            return subprocess.run(["python3", SCRIPT, image.name],
                                  text=True, capture_output=True)

    def test_valid_raw_and_dont_care_chunks(self):
        result = self.run_image(make_image([
            (RAW, 1, b"ABCD"), (DONT_CARE, 1, b"")
        ]))
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_valid_fill_crc_and_extended_headers(self):
        result = self.run_image(make_image([
            (FILL, 1, b"FILL"), (CRC32, 0, b"\x00\x00\x00\x00"),
            (DONT_CARE, 1, b"")
        ], file_header_size=32, chunk_header_size=16))
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_rejects_bad_magic(self):
        data = bytearray(make_image([(RAW, 2, b"ABCDEFGH")]))
        data[0:4] = b"NOPE"
        self.assertNotEqual(self.run_image(data).returncode, 0)

    def test_rejects_truncated_chunk_payload(self):
        data = make_image([(RAW, 2, b"ABCDEFGH")])[:-1]
        self.assertNotEqual(self.run_image(data).returncode, 0)

    def test_rejects_mismatched_block_total(self):
        data = make_image([(RAW, 1, b"ABCD")], total_blocks=2)
        self.assertNotEqual(self.run_image(data).returncode, 0)

    def test_rejects_wrong_chunk_payload_length(self):
        data = make_image([(RAW, 2, b"ABCD")])
        self.assertNotEqual(self.run_image(data).returncode, 0)

    def test_rejects_nonzero_chunk_reserved_field(self):
        data = bytearray(make_image([(RAW, 2, b"ABCDEFGH")]))
        data[FILE.size + 2] = 1
        self.assertNotEqual(self.run_image(data).returncode, 0)

    def test_rejects_unknown_chunk_type(self):
        data = make_image([(0x1234, 2, b"")])
        self.assertNotEqual(self.run_image(data).returncode, 0)

    def test_rejects_trailing_data(self):
        data = make_image([(RAW, 2, b"ABCDEFGH")]) + b"extra"
        self.assertNotEqual(self.run_image(data).returncode, 0)


if __name__ == "__main__":
    unittest.main()
