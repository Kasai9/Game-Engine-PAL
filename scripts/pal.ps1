# Shared PAL commands. Resolve paths from this script, not the caller's folder.
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path

function Show-Usage {
    Write-Host @'
Usage: .\scripts\pal.ps1 <command> [target]
  help         Show these commands.
  build game   Build all 18 game programs.
  test all     Run all game, PNG, library, and engine tests.
  run demo     Build and launch the graphical window demo.
  run menu     Build and launch the terminal menu demo.
  run arena    Use the existing Windows arena launcher.
  run game     Reserved for the future PAL game.
  clean game   Reserved; does not delete files.
'@
}

# The graphical demo needs SDL3.dll. Alire's MSYS2 keeps it outside the
# default search path, so put the folder that has it on this process's PATH
# (nothing permanent). Returns $false when SDL3 is not installed.
function Use-Sdl3 {
    $alireMsys = Join-Path $env:LOCALAPPDATA 'alire\cache\msys64'
    $flavors = if ($env:YARLIB_MSYS_FLAVOR) { @($env:YARLIB_MSYS_FLAVOR) } else { @('ucrt64', 'mingw64') }
    foreach ($flavor in $flavors) {
        $bin = Join-Path (Join-Path $alireMsys $flavor) 'bin'
        if (Test-Path (Join-Path $bin 'SDL3.dll')) {
            $env:Path = "$bin;$env:Path"
            return $true
        }
    }
    return $false
}
function Build-Game {
    if (-not (Get-Command alr -ErrorAction SilentlyContinue)) {
        throw 'Alire (alr) was not found. Install Alire and open a new terminal.'
    }
    Push-Location (Join-Path $root 'game')
    try {
        Write-Host 'Building PAL game programs...'
        & alr build | Out-Host
        return $LASTEXITCODE
    }
    finally { Pop-Location }
}

function Invoke-Checked {
    param(
        [string]$Label,
        [string]$Executable,
        [string[]]$Arguments = @(),
        [string]$WorkingDirectory = $root
    )
    if (-not (Get-Command $Executable -ErrorAction SilentlyContinue)) {
        Write-Host "FAIL: $Label (missing executable: $Executable)"
        return $false
    }
    Push-Location $WorkingDirectory
    try {
        Write-Host "Running $Label..."
        $priorPreference = $ErrorActionPreference
        try {
            $ErrorActionPreference = 'Continue'
            $output = @(& $Executable @Arguments 2>&1)
            $code = $LASTEXITCODE
        }
        finally { $ErrorActionPreference = $priorPreference }
        $output | ForEach-Object { Write-Host "$_" }
        $failures = @($output | Where-Object {
            "$_" -match '(?i)^\s*(FAIL(?:ED|URE|URES)?|ERROR|EXCEPTION)\b|\braised\s+[A-Z_]+|unhandled exception|assertion failed'
        })
        if ($code -ne 0 -or $failures.Count -gt 0) {
            Write-Host "FAIL: $Label (exit $code; reported failures: $($failures.Count))"
            return $false
        }
        Write-Host "PASS: $Label"
        return $true
    }
    catch {
        Write-Host "FAIL: $Label ($($_.Exception.Message))"
        return $false
    }
    finally { Pop-Location }
}

function Test-All {
    if ((Build-Game) -ne 0) { return 1 }
    $failed = $false
    $tests = @('test_player_logic', 'test_prefabs', 'test_level_data',
               'frame_loop_test', 'test_game_world', 'test_game_interactions',
               'test_game_actions', 'test_player_physics', 'test_game_commands',
               'test_game_simulation', 'test_game_render_view', 'test_sprite_assets',
               'test_screen_layout', 'test_sprite_images')
    foreach ($test in $tests) {
        if (-not (Invoke-Checked -Label $test -Executable (Join-Path $root "game/bin/$test.exe"))) {
            $failed = $true
        }
    }

    # Prefer the Windows Python launcher, then an available Python 3 executable.
    $python = $null
    foreach ($candidate in @(@{Command = 'py'; Prefix = @('-3')},
                             @{Command = 'python'; Prefix = @()})) {
        if (-not (Get-Command $candidate.Command -ErrorAction SilentlyContinue)) { continue }
        $prefix = $candidate.Prefix
        $priorPreference = $ErrorActionPreference
        try {
            $ErrorActionPreference = 'Continue'
            & $candidate.Command @prefix -c 'import sys; sys.exit(0 if sys.version_info.major == 3 else 1)' 2>$null | Out-Null
            if ($LASTEXITCODE -eq 0) { $python = $candidate; break }
        }
        finally { $ErrorActionPreference = $priorPreference }
    }
    if ($null -eq $python) {
        Write-Host 'FAIL: PNG verifier (Python 3 is unavailable)'
        $failed = $true
    }
    else {
        $pythonArguments = @($python.Prefix) + @('-B', (Join-Path $root 'tests/game/scripts/verify_sprite_pngs.py'))
        if (-not (Invoke-Checked -Label 'PNG file and pixel verifier' -Executable $python.Command -Arguments $pythonArguments)) {
            $failed = $true
        }
    }

    foreach ($suite in @(@{Name = 'library'; Executable = 'tests'},
                         @{Name = 'engine'; Executable = 'engine_tests'})) {
        $crate = Join-Path $root "tests/$($suite.Name)"
        if (Invoke-Checked -Label "$($suite.Name) build" -Executable 'alr' -Arguments @('build') -WorkingDirectory $crate) {
            $outputDirectory = Join-Path $root "tests/output/$($suite.Name)"
            [IO.Directory]::CreateDirectory($outputDirectory) | Out-Null
            if (-not (Invoke-Checked -Label "$($suite.Name) tests" -Executable (Join-Path $crate "bin/$($suite.Executable).exe") -WorkingDirectory $outputDirectory)) {
                $failed = $true
            }
        }
        else { $failed = $true }
    }
    if ($failed) { return 1 }
    return 0
}

$command = $args -join ' '
$valid = @('help', 'build game', 'test all', 'run demo', 'run menu',
           'run arena', 'run game', 'clean game')
# Check argument count too: a single quoted "test all" is not two arguments.
$expectedCount = if ($command -ceq 'help') { 1 } else { 2 }
if ($valid -cnotcontains $command -or $args.Count -ne $expectedCount) {
    Write-Host "Invalid command: $command"
    Show-Usage
    exit 2
}

$result = 0
Push-Location $root
try {
    switch -CaseSensitive ($command) {
        'help' { Show-Usage }
        'run game' {
            Write-Host "PAL game is not implemented yet. Use 'pal run demo' for the current graphical demo."
        }
        'clean game' { Write-Host 'PAL clean game is not implemented yet.' }
        'run arena' {
            # A child process keeps the existing launcher's environment local.
            & powershell.exe -NoProfile -File (Join-Path $PSScriptRoot 'arena.ps1')
            $result = $LASTEXITCODE
        }
        'test all' { $result = Test-All }
        default {
            $result = Build-Game
            if ($result -ne 0) { break }
            if ($command -ceq 'run demo' -or $command -ceq 'run menu') {
                $name = if ($command -ceq 'run demo') { 'window_demo' } else { 'menu_demo' }
                $exe = Join-Path $root "game/bin/$name.exe"
                if (-not (Test-Path -LiteralPath $exe -PathType Leaf)) {
                    throw "Missing executable: $exe"
                }
                if ($name -eq 'window_demo' -and -not (Use-Sdl3)) {
                    Write-Host "SDL3.dll was not found under $env:LOCALAPPDATA\alire\cache\msys64."
                    Write-Host 'Install SDL3 for Alire''s MSYS2; see CROSS_PLATFORM_SETUP.md.'
                    $result = 1
                    break
                }
                & $exe
                $result = $LASTEXITCODE
                if ($result -eq -1073741515) {
                    Write-Host 'The program could not start: a required DLL (usually SDL3.dll) was not found.'
                }
            }
        }
    }
}
catch {
    Write-Host "PAL error: $($_.Exception.Message)"
    $result = 1
}
finally { Pop-Location }
exit $result
