#!/usr/bin/env bash
# Shared PAL commands for macOS and Linux.
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)" || exit 1

usage() {
  cat <<'EOF'
Usage: ./scripts/pal.sh <command> [target]
  help         Show these commands.
  build game   Build all 18 game programs.
  test all     Run all game, PNG, library, and engine tests.
  run demo     Build and launch the graphical window demo.
  run menu     Build and launch the terminal menu demo.
  run arena    Use the platform's arena build and launcher workflow.
  run game     Reserved for the future PAL game.
  clean game   Reserved; does not delete files.
EOF
}

command_name="${1-} ${2-}"
if [[ $# -eq 1 && $1 == help ]]; then
  usage
  exit 0
fi
if [[ $# -ne 2 ]]; then
  echo 'Invalid arguments. Use an exact command and target.' >&2
  usage >&2
  exit 2
fi
case "$command_name" in
  'build game'|'test all'|'run demo'|'run menu'|'run arena') ;;
  'run game')
    echo "PAL game is not implemented yet. Use 'pal run demo' for the current graphical demo."
    exit 0 ;;
  'clean game')
    echo 'PAL clean game is not implemented yet.'
    exit 0 ;;
  *) echo "Invalid command: $command_name" >&2; usage >&2; exit 2 ;;
esac

HOST_OS="$(uname -s)" || exit 1
if [[ $HOST_OS == Darwin ]]; then
  # Match the existing macOS host selection; preserve caller SDL3 paths.
  export YARLIB_HOST_OS=macos
fi
cd "$ROOT" || exit 1

if [[ $command_name == 'run arena' && $HOST_OS == Darwin ]]; then
  exec bash "$ROOT/scripts/arena-macos.sh"
fi
if ! command -v alr >/dev/null 2>&1; then
  echo 'Alire (alr) was not found. Install Alire and open a new terminal.' >&2
  exit 1
fi
if [[ $command_name == 'run arena' ]]; then
  # Linux uses the existing SDL3/OpenGL showcase manifest and system libraries.
  (cd "$ROOT" && alr build) || exit $?
  (cd "$ROOT/showcase" && alr build) || exit $?
  cd "$ROOT/showcase" || exit 1
  exec ./bin/arena
fi

run_checked() {
  local label="$1" workdir="$2" output code
  shift 2
  echo "Running $label..."
  output="$(cd "$workdir" && "$@" 2>&1)"
  code=$?
  printf '%s\n' "$output"
  if [[ $code -ne 0 ]] || grep -Eiq '^[[:space:]]*(FAIL(ED|URE|URES)?|ERROR|EXCEPTION)([[:space:]:]|$)|(^|[[:space:]])raised[[:space:]]+[A-Z_]+|unhandled exception|assertion failed' <<< "$output"; then
    echo "FAIL: $label (exit $code; check output above)"
    return 1
  fi
  echo "PASS: $label"
}

echo 'Building PAL game programs...'
(cd "$ROOT/game" && alr build) || exit $?
case "$command_name" in
  'test all')
    tests=(test_player_logic test_prefabs test_level_data frame_loop_test
           test_game_world test_game_interactions test_game_actions
           test_player_physics test_game_commands test_game_simulation
           test_game_render_view test_sprite_assets
           test_screen_layout test_sprite_images)
    result=0
    for test in "${tests[@]}"; do
      run_checked "$test" "$ROOT" "$ROOT/game/bin/$test" || result=1
    done
    if command -v python3 >/dev/null 2>&1; then
      run_checked 'PNG file and pixel verifier' "$ROOT" python3 -B \
        "$ROOT/tests/game/scripts/verify_sprite_pngs.py" || result=1
    else
      echo 'FAIL: PNG verifier (Python 3 is unavailable)' >&2
      result=1
    fi
    for suite in library engine; do
      crate="$ROOT/tests/$suite"
      if run_checked "$suite build" "$crate" alr build; then
        output_directory="$ROOT/tests/output/$suite"
        mkdir -p "$output_directory" || exit 1
        executable=tests
        if [[ $suite == engine ]]; then executable=engine_tests; fi
        run_checked "$suite tests" "$output_directory" \
          "$crate/bin/$executable" || result=1
      else
        result=1
      fi
    done
    exit "$result" ;;
  'run demo') exec "$ROOT/game/bin/window_demo" ;;
  'run menu') exec "$ROOT/game/bin/menu_demo" ;;
esac
