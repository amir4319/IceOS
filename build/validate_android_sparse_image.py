#!/usr/bin/env python3
"""Structural and checksum validator for Android sparse images (no image expansion)."""
import argparse
import os
import struct
import sys
import zlib

MAGIC = 0xED26FF3A
FILE_HEADER = struct.Struct("<I4H4I")
CHUNK_HEADER = struct.Struct("<2H2I")
RAW, FILL, DONT_CARE, CRC32 = 0xCAC1, 0xCAC2, 0xCAC3, 0xCAC4
CRC_BUFFER = 64 * 1024
ZERO_BUFFER = bytes(CRC_BUFFER)


def _crc_zeros(crc, length):
    while length:
        count = min(length, len(ZERO_BUFFER))
        crc = zlib.crc32(ZERO_BUFFER[:count], crc)
        length -= count
    return crc


def _crc_repeated(crc, pattern, length):
    block = (pattern * (CRC_BUFFER // len(pattern) + 1))[:CRC_BUFFER]
    while length:
        count = min(length, CRC_BUFFER)
        crc = zlib.crc32(block[:count], crc)
        length -= count
    return crc


def validate(path):
    size = os.path.getsize(path)
    with open(path, "rb") as stream:
        fixed = stream.read(FILE_HEADER.size)
        if len(fixed) != FILE_HEADER.size:
            raise ValueError("truncated sparse image header")
        (magic, major, minor, file_header_size, chunk_header_size,
         block_size, total_blocks, total_chunks, image_checksum) = FILE_HEADER.unpack(fixed)
        if magic != MAGIC:
            raise ValueError("invalid Android sparse magic")
        if major != 1:
            raise ValueError("unsupported Android sparse major version: %d" % major)
        if file_header_size < FILE_HEADER.size or chunk_header_size < CHUNK_HEADER.size:
            raise ValueError("sparse header size is smaller than its defined structure")
        if block_size == 0 or block_size % 4:
            raise ValueError("invalid sparse block size")
        if total_blocks == 0 or total_chunks == 0:
            raise ValueError("sparse image declares no output blocks or chunks")
        if file_header_size > size:
            raise ValueError("file header extends beyond end of image")
        stream.seek(file_header_size)
        output_blocks = 0
        image_crc = 0
        for index in range(total_chunks):
            raw = stream.read(CHUNK_HEADER.size)
            if len(raw) != CHUNK_HEADER.size:
                raise ValueError("truncated chunk header at chunk %d" % index)
            chunk_type, reserved, chunk_blocks, total_size = CHUNK_HEADER.unpack(raw)
            if reserved != 0:
                raise ValueError("chunk %d has a nonzero reserved field" % index)
            if total_size < chunk_header_size:
                raise ValueError("chunk %d has an undersized total_size" % index)
            payload_size = total_size - chunk_header_size
            stream.seek(chunk_header_size - CHUNK_HEADER.size, os.SEEK_CUR)
            if chunk_type == RAW:
                expected = chunk_blocks * block_size
                output_blocks += chunk_blocks
            elif chunk_type == FILL:
                expected = 4
                output_blocks += chunk_blocks
            elif chunk_type == DONT_CARE:
                expected = 0
                output_blocks += chunk_blocks
            elif chunk_type == CRC32:
                expected = 4
                if chunk_blocks != 0:
                    raise ValueError("CRC32 chunk %d must not add output blocks" % index)
            else:
                raise ValueError("unknown chunk type 0x%04x at chunk %d" % (chunk_type, index))
            if payload_size != expected:
                raise ValueError("chunk %d payload size does not match its type and block count" % index)
            end = stream.tell() + payload_size
            if end > size:
                raise ValueError("chunk %d extends beyond end of image" % index)
            if chunk_type == RAW:
                remaining = payload_size
                while remaining:
                    data = stream.read(min(remaining, CRC_BUFFER))
                    if not data:
                        raise ValueError("truncated RAW payload at chunk %d" % index)
                    image_crc = zlib.crc32(data, image_crc)
                    remaining -= len(data)
            elif chunk_type == FILL:
                pattern = stream.read(4)
                image_crc = _crc_repeated(image_crc, pattern, chunk_blocks * block_size)
            elif chunk_type == DONT_CARE:
                image_crc = _crc_zeros(image_crc, chunk_blocks * block_size)
            elif chunk_type == CRC32:
                stored_crc = struct.unpack("<I", stream.read(4))[0]
                if stored_crc != image_crc:
                    raise ValueError("CRC32 chunk %d checksum mismatch" % index)
            if output_blocks > total_blocks:
                raise ValueError("chunks describe more blocks than the image header")
        if output_blocks != total_blocks:
            raise ValueError("chunk block total does not match sparse image header")
        if stream.tell() != size:
            raise ValueError("unexpected trailing bytes after final sparse chunk")
        if image_checksum and image_checksum != image_crc:
            raise ValueError("sparse image header checksum mismatch")
    return {"blocks": total_blocks, "block_size": block_size, "chunks": total_chunks,
            "major": major, "minor": minor, "image_checksum": image_checksum}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("image")
    args = parser.parse_args()
    try:
        result = validate(args.image)
    except (OSError, ValueError, struct.error) as error:
        print("INVALID: %s" % error, file=sys.stderr)
        return 1
    print("Valid Android sparse structure and checksums: %(blocks)s blocks, %(block_size)s bytes/block, %(chunks)s chunks" % result)
    print("NOTE: Expanded filesystem contents and bootability are not verified.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
