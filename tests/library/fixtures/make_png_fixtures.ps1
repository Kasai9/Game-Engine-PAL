# Regenerates the PNG decoder test fixtures in ./png with Windows' own PNG
# encoder (WPF), so the files come from an encoder independent of the
# decoder under test. Run in Windows PowerShell 5.1:
#
#     powershell -NoProfile -File tests\library\fixtures\make_png_fixtures.ps1
#
# Every image is 16 x 12 pixels. tests/library/src/tests.adb holds the
# formula for each file and compares every pixel the decoder returns.
#
#   rgba8, rgba16, rgb8, rgb16   R = 16x   G = 20y   B = 3xy mod 256   A = 255 - 12x
#   gray8, gray16                v = 16x + y
#   gray4 / gray2 / gray1        v = (x + y) mod 16 / 4 / 2
#   pal8                         index = 16x + y, entry i = (i, 255 - i, 3i mod 256)
#   pal4 / pal2a / pal1          index = (x + y) mod 16 / 4 / 2
#   *_adam7                      the same pictures, interlaced
#   gray8_key, rgb8_key          a tRNS colour key makes one pixel transparent
#   gray_alpha8                  grey v = 16x + y, alpha 255 - 12x (hand-assembled)
#   gray8_filters                the gray8 picture, row y stored with filter y mod 5
#   bad_*                        corrupt files the decoder must reject
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName PresentationCore, WindowsBase
$dir = Join-Path $PSScriptRoot 'png'
New-Item $dir -ItemType Directory -Force | Out-Null
$W = 16
$H = 12
$fmt = [System.Windows.Media.PixelFormats]

function Save-Png([string]$name, $source, [bool]$interlace = $false) {
    $enc = New-Object System.Windows.Media.Imaging.PngBitmapEncoder
    if ($interlace) { $enc.Interlace = [System.Windows.Media.Imaging.PngInterlaceOption]::On }
    $enc.Frames.Add([System.Windows.Media.Imaging.BitmapFrame]::Create($source))
    $stream = [IO.File]::Create((Join-Path $dir $name))
    $enc.Save($stream)
    $stream.Dispose()
}

function New-Source($format, $palette, [byte[]]$bytes, [int]$stride) {
    [System.Windows.Media.Imaging.BitmapSource]::Create($W, $H, 96, 96, $format, $palette, $bytes, $stride)
}

function Channel-Values([int]$x, [int]$y) {
    @((16 * $x), (20 * $y), ((3 * $x * $y) % 256), (255 - 12 * $x))
}

# Packed rows for 1, 2 and 4 bit images: first pixel in the high bits.
function Pack-Rows([scriptblock]$value, [int]$bits) {
    $rowBytes = [int][Math]::Ceiling($W * $bits / 8)
    $out = New-Object byte[] ($rowBytes * $H)
    for ($y = 0; $y -lt $H; $y++) {
        for ($x = 0; $x -lt $W; $x++) {
            $v = & $value $x $y
            $bit = $x * $bits
            $out[$y * $rowBytes + [Math]::Floor($bit / 8)] = $out[$y * $rowBytes + [Math]::Floor($bit / 8)] -bor (($v -shl (8 - $bits - ($bit % 8))) -band 255)
        }
    }
    , $out
}

function Make-Palette([int]$count, [scriptblock]$entry) {
    $colors = New-Object 'System.Windows.Media.Color[]' $count
    for ($i = 0; $i -lt $count; $i++) { $colors[$i] = & $entry $i }
    New-Object System.Windows.Media.Imaging.BitmapPalette (, $colors)
}

# --- direct colour -------------------------------------------------------
$rgba = New-Object byte[] ($W * $H * 4)
$rgb = New-Object byte[] ($W * $H * 3)
$rgba64 = New-Object byte[] ($W * $H * 8)
$rgb48 = New-Object byte[] ($W * $H * 6)
for ($y = 0; $y -lt $H; $y++) {
    for ($x = 0; $x -lt $W; $x++) {
        $c = Channel-Values $x $y
        $o = ($y * $W + $x) * 4
        $rgba[$o] = $c[2]; $rgba[$o + 1] = $c[1]; $rgba[$o + 2] = $c[0]; $rgba[$o + 3] = $c[3]
        $o = ($y * $W + $x) * 3
        $rgb[$o] = $c[2]; $rgb[$o + 1] = $c[1]; $rgb[$o + 2] = $c[0]
        $o = ($y * $W + $x) * 8
        for ($k = 0; $k -lt 4; $k++) {
            $v16 = $c[$k] * 257
            $rgba64[$o + 2 * $k] = $v16 -band 255; $rgba64[$o + 2 * $k + 1] = $v16 -shr 8
        }
        $o = ($y * $W + $x) * 6
        for ($k = 0; $k -lt 3; $k++) {
            $v16 = $c[$k] * 257
            $rgb48[$o + 2 * $k] = $v16 -band 255; $rgb48[$o + 2 * $k + 1] = $v16 -shr 8
        }
    }
}
Save-Png 'rgba8.png' (New-Source $fmt::Bgra32 $null $rgba ($W * 4))
Save-Png 'rgba8_adam7.png' (New-Source $fmt::Bgra32 $null $rgba ($W * 4)) $true
Save-Png 'rgb8.png' (New-Source $fmt::Bgr24 $null $rgb ($W * 3))
Save-Png 'rgb8_adam7.png' (New-Source $fmt::Bgr24 $null $rgb ($W * 3)) $true
Save-Png 'rgba16.png' (New-Source $fmt::Rgba64 $null $rgba64 ($W * 8))
Save-Png 'rgb16.png' (New-Source $fmt::Rgb48 $null $rgb48 ($W * 6))

# --- grey ----------------------------------------------------------------
$g8 = New-Object byte[] ($W * $H)
$g16 = New-Object byte[] ($W * $H * 2)
for ($y = 0; $y -lt $H; $y++) {
    for ($x = 0; $x -lt $W; $x++) {
        $v = 16 * $x + $y
        $g8[$y * $W + $x] = $v
        $g16[($y * $W + $x) * 2] = ($v * 257) -band 255
        $g16[($y * $W + $x) * 2 + 1] = ($v * 257) -shr 8
    }
}
Save-Png 'gray8.png' (New-Source $fmt::Gray8 $null $g8 $W)
Save-Png 'gray8_adam7.png' (New-Source $fmt::Gray8 $null $g8 $W) $true
Save-Png 'gray16.png' (New-Source $fmt::Gray16 $null $g16 ($W * 2))
Save-Png 'gray4.png' (New-Source $fmt::Gray4 $null (Pack-Rows { param($x, $y) ($x + $y) % 16 } 4) 8)
Save-Png 'gray2.png' (New-Source $fmt::Gray2 $null (Pack-Rows { param($x, $y) ($x + $y) % 4 } 2) 4)
Save-Png 'gray1.png' (New-Source $fmt::BlackWhite $null (Pack-Rows { param($x, $y) ($x + $y) % 2 } 1) 2)

# --- palette -------------------------------------------------------------
$pal8 = Make-Palette 256 { param($i) [System.Windows.Media.Color]::FromRgb($i, 255 - $i, (3 * $i) % 256) }
$p8 = New-Object byte[] ($W * $H)
for ($y = 0; $y -lt $H; $y++) { for ($x = 0; $x -lt $W; $x++) { $p8[$y * $W + $x] = (16 * $x + $y) % 256 } }
Save-Png 'pal8.png' (New-Source $fmt::Indexed8 $pal8 $p8 $W)
$pal4 = Make-Palette 16 { param($i) [System.Windows.Media.Color]::FromRgb(16 * $i, 255 - 16 * $i, 8 * $i) }
Save-Png 'pal4.png' (New-Source $fmt::Indexed4 $pal4 (Pack-Rows { param($x, $y) ($x + $y) % 16 } 4) 8)
$pal2 = Make-Palette 4 { param($i) [System.Windows.Media.Color]::FromArgb(85 * $i, 85 * $i, 255 - 85 * $i, 128) }
Save-Png 'pal2a.png' (New-Source $fmt::Indexed2 $pal2 (Pack-Rows { param($x, $y) ($x + $y) % 4 } 2) 4)
$pal1 = Make-Palette 2 { param($i) [System.Windows.Media.Color]::FromRgb(255 * $i, 40, 255 - 255 * $i) }
Save-Png 'pal1.png' (New-Source $fmt::Indexed1 $pal1 (Pack-Rows { param($x, $y) ($x + $y) % 2 } 1) 2)

# --- chunk surgery: tRNS colour keys and corrupt files -------------------
function Crc32([byte[]]$bytes) {
    $table = New-Object 'uint32[]' 256
    for ($n = 0; $n -lt 256; $n++) {
        $c = [uint32]$n
        for ($k = 0; $k -lt 8; $k++) { if ($c -band 1) { $c = [uint32](3988292384 -bxor ($c -shr 1)) } else { $c = [uint32]($c -shr 1) } }
        $table[$n] = $c
    }
    $crc = [uint32]4294967295
    foreach ($b in $bytes) { $crc = [uint32]($table[[int](($crc -bxor $b) -band 255)] -bxor ($crc -shr 8)) }
    [uint32]($crc -bxor 4294967295)
}

function Be32([uint32]$v) { [byte[]]@((($v -shr 24) -band 255), (($v -shr 16) -band 255), (($v -shr 8) -band 255), ($v -band 255)) }

# Inserts a tRNS chunk right after IHDR (the PLTE-free colour types allow it there).
function Add-Trns([string]$source, [string]$target, [byte[]]$payload) {
    $bytes = [IO.File]::ReadAllBytes((Join-Path $dir $source))
    $type = [Text.Encoding]::ASCII.GetBytes('tRNS')
    $chunk = (Be32 $payload.Length) + $type + $payload + (Be32 (Crc32 ($type + $payload)))
    $afterIhdr = 8 + 12 + 13
    [IO.File]::WriteAllBytes((Join-Path $dir $target), $bytes[0..($afterIhdr - 1)] + $chunk + $bytes[$afterIhdr..($bytes.Length - 1)])
}

# gray8_key: the pixel with value 16*3 + 7 = 55 is transparent.
Add-Trns 'gray8.png' 'gray8_key.png' ([byte[]]@(0, 55))
# rgb8_key: the pixel at x = 2, y = 3 has colour (32, 60, 18).
Add-Trns 'rgb8.png' 'rgb8_key.png' ([byte[]]@(0, 32, 0, 60, 0, 18))


# --- hand-assembled files: what the Windows encoder cannot write ----------
function Adler32([byte[]]$bytes) {
    $a = 1; $b = 0
    foreach ($v in $bytes) { $a = ($a + $v) % 65521; $b = ($b + $a) % 65521 }
    [uint32](($b * 65536) + $a)
}

function Zlib([byte[]]$raw) {
    $ms = New-Object IO.MemoryStream
    $ms.WriteByte(0x78); $ms.WriteByte(0x9C)
    $deflate = New-Object IO.Compression.DeflateStream($ms, [IO.Compression.CompressionMode]::Compress, $true)
    $deflate.Write($raw, 0, $raw.Length)
    $deflate.Dispose()
    $adler = Be32 (Adler32 $raw)
    $ms.Write($adler, 0, 4)
    , $ms.ToArray()
}

function Chunk([string]$name, [byte[]]$payload) {
    $type = [Text.Encoding]::ASCII.GetBytes($name)
    (Be32 $payload.Length) + $type + $payload + (Be32 (Crc32 ($type + $payload)))
}

function Write-Png([string]$name, [int]$depth, [int]$colorType, [byte[]]$scanlines) {
    $header = (Be32 $W) + (Be32 $H) + [byte[]]@($depth, $colorType, 0, 0, 0)
    $bytes = [byte[]]@(137, 80, 78, 71, 13, 10, 26, 10) + (Chunk 'IHDR' $header) + (Chunk 'IDAT' (Zlib $scanlines)) + (Chunk 'IEND' ([byte[]]@()))
    [IO.File]::WriteAllBytes((Join-Path $dir $name), $bytes)
}

# gray_alpha8: grey 16x + y with alpha 255 - 12x, all rows unfiltered.
$ga = New-Object System.Collections.Generic.List[byte]
for ($y = 0; $y -lt $H; $y++) {
    $ga.Add(0)
    for ($x = 0; $x -lt $W; $x++) { $ga.Add([byte](16 * $x + $y)); $ga.Add([byte](255 - 12 * $x)) }
}
Write-Png 'gray_alpha8.png' 8 4 $ga.ToArray()

# gray8_filters: the gray8 picture with row y stored using filter (y mod 5):
# none, sub, up, average, Paeth. The image is the same as gray8.png.
function Paeth([int]$a, [int]$b, [int]$c) {
    $p = $a + $b - $c; $pa = [Math]::Abs($p - $a); $pb = [Math]::Abs($p - $b); $pc = [Math]::Abs($p - $c)
    if ($pa -le $pb -and $pa -le $pc) { $a } elseif ($pb -le $pc) { $b } else { $c }
}
$rows = @()
for ($y = 0; $y -lt $H; $y++) { $r = New-Object byte[] $W; for ($x = 0; $x -lt $W; $x++) { $r[$x] = 16 * $x + $y }; $rows += , $r }
$fl = New-Object System.Collections.Generic.List[byte]
for ($y = 0; $y -lt $H; $y++) {
    $method = $y % 5
    $fl.Add($method)
    for ($x = 0; $x -lt $W; $x++) {
        $a = if ($x -gt 0) { $rows[$y][$x - 1] } else { 0 }
        $b = if ($y -gt 0) { $rows[$y - 1][$x] } else { 0 }
        $cc = if ($x -gt 0 -and $y -gt 0) { $rows[$y - 1][$x - 1] } else { 0 }
        $pred = switch ($method) { 0 { 0 } 1 { $a } 2 { $b } 3 { [Math]::Floor(($a + $b) / 2) } 4 { Paeth $a $b $cc } }
        $fl.Add([byte](($rows[$y][$x] - $pred + 256) % 256))
    }
}
Write-Png 'gray8_filters.png' 8 0 $fl.ToArray()
$good = [IO.File]::ReadAllBytes((Join-Path $dir 'rgba8.png'))
[IO.File]::WriteAllBytes((Join-Path $dir 'bad_truncated.png'), $good[0..99])
$flipped = $good.Clone()
$flipped[60] = $flipped[60] -bxor 255          # inside the image data: its CRC no longer matches
[IO.File]::WriteAllBytes((Join-Path $dir 'bad_crc.png'), $flipped)
$notPng = $good.Clone()
$notPng[1] = 0x51                              # signature says "Q" not "P"
[IO.File]::WriteAllBytes((Join-Path $dir 'bad_signature.png'), $notPng)

Get-ChildItem $dir | Sort-Object Name | ForEach-Object { '{0,-20} {1,6} bytes' -f $_.Name, $_.Length }
