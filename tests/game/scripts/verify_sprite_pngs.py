import struct
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]

ASSETS = (
    ROOT
    / "tests"
    / "output"
    / "game"
    / "sprite_assets"
    / "game"
    / "assets"
    / "sprites"
)

SIGNATURE = b"\x89PNG\r\n\x1a\n"

MAGENTA = (255, 0, 255, 255)
BLACK = (0, 0, 0, 255)

LONG_KEY = "fixture_abcdefghijklmnopqrstuvwx"


def decode_png(path):
    data = path.read_bytes()

    assert data.startswith(SIGNATURE), (
        f"{path.name}: invalid PNG signature"
    )

    offset = len(SIGNATURE)
    dimensions = None
    idat_parts = []
    found_end = False

    while offset < len(data):
        assert offset + 12 <= len(data), (
            f"{path.name}: incomplete PNG chunk"
        )

        length = struct.unpack_from(
            ">I", data, offset
        )[0]

        offset += 4

        chunk_type = data[offset:offset + 4]
        offset += 4

        assert offset + length + 4 <= len(data), (
            f"{path.name}: truncated PNG data"
        )

        payload = data[offset:offset + length]
        offset += length

        expected_crc = struct.unpack_from(
            ">I", data, offset
        )[0]

        offset += 4

        calculated_crc = (
            zlib.crc32(chunk_type + payload)
            & 0xFFFFFFFF
        )

        assert expected_crc == calculated_crc, (
            f"{path.name}: invalid chunk CRC"
        )

        if chunk_type == b"IHDR":
            assert dimensions is None, (
                f"{path.name}: duplicate IHDR"
            )

            assert length == 13, (
                f"{path.name}: invalid IHDR length"
            )

            dimensions = struct.unpack(
                ">IIBBBBB", payload
            )

        elif chunk_type == b"IDAT":
            idat_parts.append(payload)

        elif chunk_type == b"IEND":
            assert length == 0, (
                f"{path.name}: invalid IEND"
            )
            found_end = True
            break

    assert found_end, f"{path.name}: missing IEND"
    assert offset == len(data), (
        f"{path.name}: unexpected trailing data"
    )

    assert dimensions is not None, (
        f"{path.name}: missing IHDR"
    )

    width, height, depth, color, comp, flt, interlace = (
        dimensions
    )

    assert (
        width == 128
        and height == 128
        and depth == 8
        and color == 6
        and comp == 0
        and flt == 0
        and interlace == 0
    ), f"{path.name}: unexpected image format"

    assert idat_parts, (
        f"{path.name}: missing IDAT"
    )

    raw = zlib.decompress(b"".join(idat_parts))

    row_size = 1 + 4 * width

    assert len(raw) == row_size * height, (
        f"{path.name}: unexpected decoded data size"
    )

    pixels = []

    for y in range(height):
        start = y * row_size

        assert raw[start] == 0, (
            f"{path.name}: unsupported row filter"
        )

        row = raw[start + 1:start + row_size]

        pixels.append(
            [
                tuple(row[x * 4:x * 4 + 4])
                for x in range(width)
            ]
        )

    return pixels


def text_bands(pixels):
    rows_with_text = []

    for y in range(4, 124):
        if any(
            pixels[y][x] == BLACK
            for x in range(4, 124)
        ):
            rows_with_text.append(y)

    if not rows_with_text:
        return []

    bands = []
    start = rows_with_text[0]
    previous = start

    for y in rows_with_text[1:]:
        if y > previous + 1:
            bands.append((start, previous))
            start = y

        previous = y

    bands.append((start, previous))
    return bands


def check_placeholder(name):
    path = ASSETS / f"{name}.png"
    pixels = decode_png(path)

    palette = {
        pixel
        for row in pixels
        for pixel in row
    }

    assert palette == {MAGENTA, BLACK}, (
        f"{name}: incorrect placeholder colors"
    )

    # Verify the required four-pixel black border.
    for y in range(128):
        for x in range(128):
            if (
                x < 4
                or x >= 124
                or y < 4
                or y >= 124
            ):
                assert pixels[y][x] == BLACK, (
                    f"{name}: incorrect black border"
                )

    ink = [
        (x, y)
        for y in range(4, 124)
        for x in range(4, 124)
        if pixels[y][x] == BLACK
    ]

    assert len(ink) >= 50, (
        f"{name}: missing interior label pixels"
    )

    left = min(x for x, _ in ink)
    right = max(x for x, _ in ink)

    center_x = (left + right) / 2

    assert abs(center_x - 63.5) <= 20, (
        f"{name}: identifying text is not centered"
    )

    assert text_bands(pixels), (
        f"{name}: no identifiable text rows"
    )

    print(
        f"PASS: {name}.png decodes as a labeled "
        "128x128 RGBA placeholder"
    )

    return pixels


def main():
    assert ASSETS.is_dir(), (
        "Missing test asset directory. "
        "Run test_sprite_assets.exe first."
    )

    expected = (
        "fixture_missing",
        "fixture_direct",
        "fixture_switch_on",
        "fixture_switch_off",
        LONG_KEY,
    )

    decoded = {}

    for name in expected:
        decoded[name] = check_placeholder(name)

    # Different sprite names must produce distinguishable
    # label artwork.
    assert (
        decoded["fixture_switch_on"]
        != decoded["fixture_switch_off"]
    ), "Different sprite keys produced identical images"

    print(
        "PASS: Different sprite names produce "
        "distinct placeholder images"
    )

    # A long, valid sprite name must not simply disappear.
    long_bands = text_bands(decoded[LONG_KEY])
    short_bands = text_bands(decoded["fixture_missing"])

    assert len(long_bands) > len(short_bands), (
        "Long sprite key does not show an additional "
        "text row; inspect the text-wrapping logic"
    )

    print(
        "PASS: Long sprite key uses additional "
        "text rows"
    )

    custom = decode_png(
        ASSETS / "fixture_custom.png"
    )

    assert custom[0][0] == (12, 34, 56, 255), (
        "Existing custom image background was changed"
    )

    assert custom[64][64] == (255, 255, 255, 255), (
        "Existing custom image artwork was changed"
    )

    print(
        "PASS: Existing custom PNG artwork is intact"
    )

    assert not (
        ASSETS / "fixture_hidden.png"
    ).exists(), (
        "A non-drawable object unexpectedly created an asset"
    )

    print(
        "PASS: Hidden render item did not create a PNG"
    )

    print(
        "All PNG file and pixel validation checks passed."
    )


if __name__ == "__main__":
    try:
        main()
    except (
        AssertionError,
        FileNotFoundError,
        ValueError,
        zlib.error,
    ) as exc:
        print(f"FAIL: {exc}")
        raise SystemExit(1)
