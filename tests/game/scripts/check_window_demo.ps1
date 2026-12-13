# Runs the graphical demo through scripted key presses and checks the result
# of each one. It opens a real window briefly for every scenario, so it needs
# a display and is not part of `pal test all`.
#
#     .\tests\game\scripts\check_window_demo.ps1
#
# Each scenario runs the real gameplay simulation against the real
# game/levels/menu.txt. The expected cells come from the gameplay rules, not
# from the renderer: if the rules change, these expectations change with them.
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

# menu.txt: the player spawns at column 3, row 5; a crate sits at column 11;
# the key is at column 9, row 3; walls at columns 1 and 20.
$scenarios = @(
    @{ Name = 'walk right six ticks';          Frames = 40;  Script = 'd+1,d-31';                    Cell = '(9,5)';  Collected = 0 },
    @{ Name = 'walk left into the wall';       Frames = 60;  Script = 'a+1,a-40';                    Cell = '(2,5)';  Collected = 0 },
    @{ Name = 'the crate blocks the player';   Frames = 210; Script = 'd+1,d-200';                   Cell = '(10,5)'; Collected = 0 },
    @{ Name = 'push the crate to the wall';    Frames = 260; Script = 'e+1,d+1,d-250,e-250';         Cell = '(18,5)'; Collected = 0 },
    @{ Name = 'jump rises to the ceiling';     Frames = 12;  Script = 'space+1';                     Cell = '(3,2)';  Collected = 0 },
    @{ Name = 'jump lands back on the floor';  Frames = 80;  Script = 'space+1';                     Cell = '(3,5)';  Collected = 0 },
    @{ Name = 'jump under the key collects it'; Frames = 90; Script = 'd+1,d-31,space+36,space-37';  Cell = '(9,5)';  Collected = 1 }
)

$failures = 0
Push-Location $root
try {
    foreach ($s in $scenarios) {
        $line = & $exe --frames $s.Frames --script $s.Script 2>&1 | Select-Object -Last 1
        $ok = ($LASTEXITCODE -eq 0) -and ($line -match "collected $($s.Collected),") -and ($line -match [regex]::Escape("player at $($s.Cell)")) -and ($line -match 'failed 0')
        if ($ok) { Write-Host "PASS  $($s.Name)" }
        else { Write-Host "FAIL  $($s.Name): expected player at $($s.Cell), collected $($s.Collected); got: $line"; $failures++ }
    }
}
finally { Pop-Location }

if ($failures -gt 0) { Write-Host "$failures scenario(s) failed."; exit 1 }
Write-Host 'All window demo scenarios passed.'
