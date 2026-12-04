#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
mkdir -p .runtime/models

uv venv --allow-existing --python 3.12 .runtime/venv
uv pip install --python .runtime/venv/bin/python \
  https://github.com/jundot/omlx/releases/download/v0.8.5/omlx-0.8.5-cp312-cp312-macosx_15_0_universal2.whl

HF_XET_HIGH_PERFORMANCE=1 uv run --no-project --with huggingface_hub hf download \
  mlx-community/Inkling-2-Mini-oQ3e-mtp \
  --revision 5552e32ec7a50fa8e9b0bfe2002aab72f8b78975 \
  --local-dir .runtime/models/Inkling-2-Mini-oQ3e-mtp --max-workers 3
