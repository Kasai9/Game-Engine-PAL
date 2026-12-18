# Runs the graphical demo through scripted key presses and checks the result
# of each one. It opens a real window briefly for every scenario, so it needs
# a display and is not part of `pal test all`.
#
#     .\tests\game\scripts\check_window_demo.ps1
#
# Each scenario runs the real gameplay simulation against the 20x6 fixture.
#
# Run one loop step per frame (--frames), a gameplay tick every fifth frame,
# so results do not depend on how fast the computer is.
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path
$exe = Join-Path $root 'game\bin\window_demo.exe'
if (-not (Test-Path $exe)) { throw "Build first: cd game; alr build   (missing $exe)" }

# On Windows the SDL3 libraries live in Alire's MSYS2 folder.
$msys = Join-Path $env:LOCALAPPDATA 'alire\cache\msys64\mingw64\bin'
if (Test-Path $msys) { $env:PATH = "$msys;$env:PATH" }

# The player spawns at column 3, row 5; a crate sits at column 11;
# the key is at column 9, row 3; walls at columns 1 and 20.
$scenarios = @(
    @{ Name = 'restart during ascent snaps both snapshots'; Frames = 10; Script = 'w+1,r+6'; Cell = '(3,5)'; Collected = 0; Detail = 'midpoint y 256, shadows 0' },
    @{ Name = 'level disables shadow creation'; Level = 'tests/game/fixtures/message_regions.txt'; Frames = 10; Script = 'd+1,d-6,space+6'; Cell = '(3,3)'; Collected = 0; Detail = 'ticks 2,.*shadows 0' },
    @{ Name = 'level allows exactly one shadow'; Level = 'tests/game/fixtures/settings_partial.txt'; Frames = 15; Script = 'space+1,space-6,space+11'; Cell = '(1,1)'; Collected = 0; Detail = 'ticks 2,.*shadows 1' },
    @{ Name = 'terminal freezes an active replay'; Level = 'tests/game/fixtures/settings_terminal.txt'; Frames = 50; Script = 'd+1,d-6,space+12,space-15,e+21,e-26'; Cell = '(4,3)'; Collected = 0; Detail = 'ticks 1,.*shadows 1,.*settings OPEN' },
    @{ Name = 'pull reverses a real crate push'; Level = 'tests/game/fixtures/settings_terminal.txt'; Frames = 15; Script = 'e+1,d+1,d-11,a+11'; Cell = '(5,3)'; Collected = 0; Detail = 'clip PULL' },
    @{ Name = 'death and rebirth at hazard'; Level = 'tests/game/fixtures/message_regions.txt'; Frames = 30; Script = 'd+1'; Cell = '(2,3)'; Collected = 0; Detail = 'clip REBIRTH 1,.*death TRUE,.*caption  alpha 0' },
    @{ Name = 'death effect expires'; Level = 'tests/game/fixtures/message_regions.txt'; Frames = 62; Script = 'd+1,d-30'; Cell = '(2,3)'; Collected = 0; Detail = 'clip IDLE 1,.*death FALSE' },
    @{ Name = 'message region fades in'; Level = 'tests/game/fixtures/message_regions.txt'; Frames = 5; Script = 'd+1'; Cell = '(3,3)'; Collected = 0; Detail = 'caption FIND THE SWITCH alpha 127' },
    @{ Name = 'next region replaces message'; Level = 'tests/game/fixtures/message_regions.txt'; Frames = 15; Script = 'd+1'; Cell = '(5,3)'; Collected = 0; Detail = 'caption GATE OPEN alpha 255' },
    @{ Name = 'empty region fades out'; Level = 'tests/game/fixtures/message_regions.txt'; Frames = 20; Script = 'd+1'; Cell = '(6,3)'; Collected = 0; Detail = 'caption GATE OPEN alpha 170' },
    @{ Name = 'message hidden after fade'; Level = 'tests/game/fixtures/message_regions.txt'; Frames = 30; Script = 'd+1,d-21'; Cell = '(6,3)'; Collected = 0; Detail = 'caption  alpha 0' },
    @{ Name = 'terminal pauses live ticks and ignores Q'; Level = 'tests/game/fixtures/settings_terminal.txt'; Frames = 35; Script = 'e+1,e-6,q+10,q-12,space+15'; Cell = '(4,3)'; Collected = 0; Detail = 'ticks 0,.*shadows 0,.*settings OPEN ROW 0' },
    @{ Name = 'settings navigation and close'; Level = 'tests/game/fixtures/settings_terminal.txt'; Frames = 30; Script = 'e+1,e-6,up+8,up-10,enter+12,enter-14,d+17,d-21'; Cell = '(5,3)'; Collected = 0; Detail = 'settings CLOSED ROW 14' },
    @{ Name = 'settings conflict rejected then rebind'; Level = 'tests/game/fixtures/settings_terminal.txt'; Frames = 35; Script = 'e+1,e-6,enter+8,enter-10,d+12,d-14,j+16,j-18,escape+20,escape-22,j+24,j-28'; Cell = '(3,3)'; Collected = 0; Detail = 'settings CLOSED ROW 0 LEFT J' },
    @{ Name = 'interact and move near terminal'; Level = 'tests/game/fixtures/settings_terminal.txt'; Frames = 10; Script = 'e+1,d+1'; Cell = '(6,3)'; Collected = 0; Detail = 'clip PUSH.*settings CLOSED' },
    @{ Name = 'settings starts on default theme'; Level = 'tests/game/fixtures/settings_terminal.txt'; Frames = 28; Script = 'e+1,e-6,up+8,up-10,up+12,up-14'; Cell = '(4,3)'; Collected = 0; Detail = 'settings OPEN ROW 13 LEFT A THEME default' },
    @{ Name = 'walk frame 1'; Frames = 5; Script = 'd+1'; Cell = '(4,5)'; Collected = 0; Detail = 'clip WALK 1' },
    @{ Name = 'walk frame 3'; Frames = 20; Script = 'd+1'; Cell = '(7,5)'; Collected = 0; Detail = 'clip WALK 3' },
    @{ Name = 'jump ascent frame'; Frames = 5; Script = 'w+1'; Cell = '(3,4)'; Collected = 0; Detail = 'clip JUMP 1' },
    @{ Name = 'jump descent frame'; Frames = 35; Script = 'w+1'; Cell = '(3,3)'; Collected = 0; Detail = 'clip JUMP 3' },
    @{ Name = 'water surface cycles'; Level = 'tests/game/fixtures/environment.txt'; Frames = 15; Script = 'w+1'; Cell = '(2,6)'; Collected = 0; Detail = 'water frame 2' },
    @{ Name = 'shadow holds gate for live player'; Level = 'tests/game/fixtures/shadow_lab.txt'; Frames = 55; Script = 'd+1,d-11,space+16,space-18,d+21,d-46'; Cell = '(7,4)'; Collected = 0; Detail = 'shadows 1' },
    @{ Name = 'land on replay platform'; Level = 'tests/game/fixtures/shadow_lab.txt'; Frames = 100; Script = 'd+1,d-11,space+16,space-18,w+31,d+31,d-41'; Cell = '(4,3)'; Collected = 0; Detail = 'shadows 1' },
    @{ Name = 'Space creates first shadow'; Frames = 20; Script = 'd+1,d-10,space+12'; Cell = '(3,5)'; Collected = 0; Detail = 'shadows 1' },
    @{ Name = 'second shadow'; Frames = 30; Script = 'space+6,space-8,space+16'; Cell = '(3,5)'; Collected = 0; Detail = 'shadows 2' },
    @{ Name = 'capacity keeps live attempt'; Frames = 40; Script = 'space+6,space-8,space+16,space-18,d+21,d-27,space+31'; Cell = '(4,5)'; Collected = 0; Detail = 'shadows 2' },
    @{ Name = 'R clears shadows'; Frames = 35; Script = 'space+6,space-8,d+16,d-21,r+26'; Cell = '(3,5)'; Collected = 0; Detail = 'shadows 0' },
    @{ Name = 'walk right six ticks';          Frames = 40;  Script = 'd+1,d-31';                    Cell = '(9,5)';  Collected = 0 },
    @{ Name = 'walk left into the wall';       Frames = 60;  Script = 'a+1,a-40';                    Cell = '(2,5)';  Collected = 0 },
    @{ Name = 'the crate blocks the player';   Frames = 210; Script = 'd+1,d-200';                   Cell = '(10,5)'; Collected = 0 },
    @{ Name = 'push the crate to the wall';    Frames = 260; Script = 'e+1,d+1,d-250,e-250';         Cell = '(18,5)'; Collected = 0 },
    @{ Name = 'jump peaks two rows up';        Frames = 20;  Script = 'w+1';                     Cell = '(3,3)';  Collected = 0 },
    @{ Name = 'fractional apex ascent'; Frames = 20; Script = 'w+1'; Cell = '(3,3)'; Collected = 0; Detail = 'midpoint y 134' },
    @{ Name = 'fractional apex descent'; Frames = 30; Script = 'w+1'; Cell = '(3,3)'; Collected = 0; Detail = 'midpoint y 135' },
    @{ Name = 'jump lands back on the floor';  Frames = 80;  Script = 'w+1';                     Cell = '(3,5)';  Collected = 0 },
    @{ Name = 'jump under the key collects it'; Frames = 90; Script = 'd+1,d-31,w+36,w-37';  Cell = '(9,5)';  Collected = 1 }
)

$failures = 0
Push-Location $root
try {
    foreach ($s in $scenarios) {
        $level = if ($s.Level) { $s.Level } else { 'tests/game/fixtures/reference_menu.txt' }
        $line = & $exe $level --frames $s.Frames --script $s.Script 2>&1 | Select-Object -Last 1
        $ok = ($LASTEXITCODE -eq 0) -and ($line -match "collected $($s.Collected),") -and ($line -match [regex]::Escape("player at $($s.Cell)")) -and ($line -match 'failed 0')
        if ($s.Detail) { $ok = $ok -and ($line -match $s.Detail) }
        if ($ok) { Write-Host "PASS  $($s.Name)" }
        else { Write-Host "FAIL  $($s.Name): expected player at $($s.Cell), collected $($s.Collected); got: $line"; $failures++ }
    }
}
finally { Pop-Location }

# Exercise an optional, partial theme in a temporary game root. Compare two
# screenshots after closing settings so the text on the overlay cannot affect
# the result. The fixture's ground is themed, but its crate must match.
$tempRoot = [IO.Path]::GetTempPath()
$themeTrial = Join-Path $tempRoot ('pal-theme-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $themeTrial | Out-Null
try {
    $sprites = Join-Path $themeTrial 'game/assets/sprites'
    $theme = Join-Path $themeTrial 'game/assets/themes/fixture'
    $levels = Join-Path $themeTrial 'game/levels'
    New-Item -ItemType Directory -Path "$sprites/animations", $theme, $levels -Force | Out-Null
    Copy-Item -LiteralPath (Join-Path $root 'tests/game/fixtures/settings_terminal.txt') -Destination "$levels/menu.txt"
    foreach ($key in 'player', 'ground', 'wooden_crate', 'switch_on') {
        Copy-Item -LiteralPath "$root/game/assets/sprites/$key.png" -Destination $sprites
    }
    Copy-Item -LiteralPath "$root/game/assets/sprites/animations/rebirth" -Destination "$sprites/animations" -Recurse
    Copy-Item -LiteralPath "$sprites/player.png" -Destination "$theme/ground.png"
    Push-Location $themeTrial
    try {
        foreach ($name in 'default', 'fixture') {
            $adjust = if ($name -eq 'fixture') { ',right+16,right-18' } else { '' }
            $keys = 'e+1,e-6,up+8,up-10,up+12,up-14' + $adjust + ',escape+20,escape-22'
            $result = & $exe --frames 64 --script $keys --shot "$name.png" | Select-Object -Last 1
            if ($LASTEXITCODE -ne 0 -or $result -notmatch "failed 0,.*settings CLOSED.*THEME $name,") {
                throw "Theme fixture failed to load $name. $result"
            }
        }
        Add-Type -AssemblyName System.Drawing
        $original = [Drawing.Bitmap]::new("$themeTrial/default.png")
        $selected = [Drawing.Bitmap]::new("$themeTrial/fixture.png")
        try {
            function Test-TileMatches([int]$left, [int]$top) {
                for ($y = $top; $y -lt $top + 64; $y++) {
                    for ($x = $left; $x -lt $left + 64; $x++) {
                        if ($original.GetPixel($x, $y) -ne $selected.GetPixel($x, $y)) { return $false }
                    }
                }
                return $true
            }
            if ((Test-TileMatches 352 424) -or -not (Test-TileMatches 608 360)) {
                throw 'Theme did not replace the ground or preserve the default crate'
            }
            Write-Host 'PASS  partial theme overrides ground and preserves default crate pixels'
        } finally { $original.Dispose(); $selected.Dispose() }
    } finally { Pop-Location }
} finally {
    $resolved = (Resolve-Path -LiteralPath $themeTrial).Path
    if ([IO.Path]::GetDirectoryName($resolved) -eq $tempRoot.TrimEnd('\', '/')) {
        Remove-Item -LiteralPath $resolved -Recurse -Force
    }
}

if ($failures -gt 0) { Write-Host "$failures scenario(s) failed."; exit 1 }
Write-Host 'All window demo scenarios passed.'
