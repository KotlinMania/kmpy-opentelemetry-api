#!/usr/bin/env bash
set -euo pipefail
root=$(cd -- "$(dirname -- "$0")/.." && pwd)
cli=${PYTHON_KOTLIN_ANTLR:-"$root/../python-kotlin-antlr/build/local-python-proof/python-kotlin-antlr.kexe"}
source_root="$root/tmp/opentelemetry_api-1.46.1/src/opentelemetry"
output_root="$root/src/common/commonMain/kotlin"
provenance_prefix="upstream-python: opentelemetry-api v1.46.1 opentelemetry_api-1.46.1/src/opentelemetry/"
modules=(
    _logs/__init__.py
    _logs/severity/__init__.py
    attributes/__init__.py
    baggage/__init__.py
    baggage/propagation/__init__.py
    context/__init__.py
    context/context.py
    context/contextvars_context.py
    environment_variables/__init__.py
    logs/__init__.py
    logs/_internal/__init__.py
    metrics/__init__.py
    metrics/_internal/__init__.py
    metrics/_internal/instrument.py
    metrics/_internal/observation.py
    propagate/__init__.py
    propagators/_envcarrier.py
    propagators/composite.py
    propagators/textmap.py
    trace/__init__.py
    trace/propagation/__init__.py
    trace/propagation/tracecontext.py
    trace/span.py
    trace/status.py
    util/_compat.py
    util/_decorator.py
    util/_importlib_metadata.py
    util/_kwargs.py
    util/_once.py
    util/_providers.py
    util/re.py
    util/types.py
    version/__init__.py
)
module=
check=false
while (($#)); do
    case $1 in
        --check) check=true; shift ;;
        --module)
            if [[ -z ${2:-} ]]; then
                echo 'Usage: regenerate-python.sh [--check] [--module <Python module>]' >&2
                exit 2
            fi
            found=false
            for m in "${modules[@]}"; do
                if [[ $m == "$2" ]]; then found=true; break; fi
            done
            $found || { echo "Unknown opentelemetry-api module: $2" >&2; exit 2; }
            module=$2; shift 2 ;;
        *) echo 'Usage: regenerate-python.sh [--check] [--module <Python module>]' >&2; exit 2 ;;
    esac
done
mkdir -p "$root/build"
scratch=$(mktemp -d "$root/build/regenerate-python.XXXXXXXX")
trap 'rm -rf -- "$scratch"' EXIT
"$cli" plan-modules io.github.kotlinmania.opentelemetryapi "${modules[@]}" > "$scratch/layout"
selected_outputs=()
while IFS=$'\t' read -r input package output kind; do
    [[ "$kind" == source ]] || { echo "Stub emission is not supported: $input" >&2; exit 2; }
    mkdir -p "$scratch/${output%/*}"
    if [[ -z $module || $module == "$input" ]]; then
        selected_outputs+=("$input"$'\t'"$output")
    fi
done < "$scratch/layout"
(("${#selected_outputs[@]}" > 0))
"$cli" translate-batch \
    --package-prefix io.github.kotlinmania.opentelemetryapi \
    --source-root "$source_root" \
    --external-root "typing_extensions:io.github.kotlinmania.typingextensions=$root/../kmpy-typing-extensions/tmp/typing_extensions-4.16.0/src" \
    --output-root "$scratch" \
    --provenance-prefix "$provenance_prefix" \
    "${modules[@]}"
for entry in "${selected_outputs[@]}"; do
    input=${entry%%$'\t'*}
    output=${entry#*$'\t'}
    dest="$output_root/$output"
    provenance="// $provenance_prefix$input"
    if [[ -e $dest || -L $dest ]]; then
        if [[ ! -f $dest || -L $dest ]] || [[ $(head -n 1 -- "$dest") != "$provenance" ]]; then
            echo "Refusing to replace a file without matching provenance: $dest" >&2
            exit 2
        fi
    fi
    if $check; then
        cmp "$scratch/$output" "$dest"
    else
        mkdir -p "$output_root/${output%/*}"
        mv -f -- "$scratch/$output" "$dest"
    fi
done
