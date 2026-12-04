#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
model=.runtime/models/Inkling-2-Mini-oQ3e-mtp
for shard in 00001 00002 00003; do
  if [ ! -f "$model/model-$shard-of-00003.safetensors" ]; then
    printf '%s\n' 'Model download incomplete. Run scripts/setup-model.sh first.' >&2
    exit 1
  fi
done
mkdir -p .runtime/omlx
if [ ! -e .runtime/omlx/model_settings.json ]; then
  cat > .runtime/omlx/model_settings.json <<'JSON'
{
  "version": 3,
  "models": {
    "Inkling-2-Mini-oQ3e-mtp": {
      "max_context_window": 8192,
      "max_tokens": 512,
      "temperature": 0,
      "activation_fp16_enabled": true,
      "enable_thinking": false,
      "mtp_enabled": false
    }
  }
}
JSON
fi

exec .runtime/venv/bin/omlx serve \
  --base-path "$PWD/.runtime/omlx" \
  --model-dir "$PWD/.runtime/models" \
  --host 127.0.0.1 --port 18765 --headless --no-hf-cache \
  --max-concurrent-requests 1 \
  --paged-ssd-cache-dir "$PWD/.runtime/omlx/prefix-cache" \
  --paged-ssd-cache-max-size 1GB
