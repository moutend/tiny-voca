#!/bin/bash
set -euo pipefail

usage() {
    cat <<'EOF'
Usage: scripts/speak-macos.sh "English text" [--voice M2|F2] [--output FILE.wav] [--file MODEL.gguf]

Plays speech with afplay. Use --output to keep the WAV and --file to use a local model.
EOF
}

if [[ ${1:-} == --help || ${1:-} == -h ]]; then
    usage
    exit 0
fi
if (( $# == 0 )) || [[ -z ${1//[[:space:]]/} || $1 == --* ]]; then
    usage >&2
    exit 2
fi

args=("$1")
shift
output=
while (( $# )); do
    case "$1" in
        --voice|--file|--output)
            if (( $# < 2 )) || [[ -z $2 || $2 == --* ]]; then
                printf 'Missing value for %s\n' "$1" >&2
                exit 2
            fi
            if [[ $1 == --output ]]; then
                output=$2
            else
                args+=("$1" "$2")
            fi
            shift 2
            ;;
        *)
            printf 'Unknown argument: %s\n' "$1" >&2
            usage >&2
            exit 2
            ;;
    esac
done

if [[ ! -x /usr/bin/afplay ]]; then
    printf 'This script requires macOS and afplay.\n' >&2
    exit 1
fi
if ! command -v node >/dev/null; then
    printf 'Node.js 22 or later must be available on PATH.\n' >&2
    exit 1
fi

if [[ -z $output ]]; then
    temp_dir=$(mktemp -d "${TMPDIR:-/tmp}/tiny-voca.XXXXXXXX")
    output="$temp_dir/speech.wav"
    trap 'rm -f -- "$temp_dir/speech.wav"; rmdir -- "$temp_dir"' EXIT
    trap 'exit 130' INT
    trap 'exit 143' TERM
fi
if [[ $output != /* ]]; then
    output="$PWD/$output"
fi

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
node "$script_dir/../js/say.mjs" "${args[@]}" --output "$output"
/usr/bin/afplay "$output"
