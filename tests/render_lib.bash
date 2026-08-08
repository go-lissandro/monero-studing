# Shared helpers for installer rendering tests.
# Sourced by install_render_test.bats.

assert_success() {
  if [[ "$status" -ne 0 ]]; then
    echo "expected exit 0, got $status" >&2
    return 1
  fi
}

assert_output_contains() {
  local needle="$1"
  if [[ "$output" != *"$needle"* ]]; then
    echo "output does not contain: $(printf '%q' "$needle")" >&2
    echo "----- actual output -----" >&2
    printf '%s\n' "$output" >&2
    echo "-------------------------" >&2
    return 1
  fi
}

refute_output_contains() {
  local needle="$1"
  if [[ "$output" == *"$needle"* ]]; then
    echo "output unexpectedly contains: $(printf '%q' "$needle")" >&2
    echo "----- actual output -----" >&2
    printf '%s\n' "$output" >&2
    echo "-------------------------" >&2
    return 1
  fi
}