#!/usr/bin/env bash
# Puts the LTX-2.5 files where ComfyUI looks, then starts the worker.
# Preferred: the endpoint's RunPod cached model Patarapoom/ltx25-render (byte-identical copies of the 5 render files of
# Lightricks/LTX-2.5 via comfyicu/LTX-2.5; 40 GB, downloaded once per host by RunPod, not billed). Without the cache the
# worker downloads the same files itself, which takes minutes of paid GPU time: set the endpoint's Model field.
set -euo pipefail
REPO=Patarapoom/ltx25-render
SNAP=$(ls -d /runpod-volume/huggingface-cache/hub/models--Patarapoom--ltx25-render/snapshots/*/ 2>/dev/null | head -n 1 || true)
if [ -n "$SNAP" ]; then
  echo "worker: LTX-2.5 from the RunPod model cache at $SNAP"
  (cd "$SNAP" && find -L . -name '*.safetensors') | while read -r f; do
    mkdir -p "/comfyui/models/$(dirname "$f")"
    ln -sf "$SNAP/$f" "/comfyui/models/$f"
  done
else
  echo "worker: no model cache on this host, downloading LTX-2.5 (~40 GB)"
  HF_XET_HIGH_PERFORMANCE=1 huggingface-cli download "$REPO" --include '*.safetensors' --local-dir /comfyui/models
fi
ls -la /comfyui/models/diffusion_models /comfyui/models/text_encoders /comfyui/models/vae /comfyui/models/latent_upscale_models
exec /start.sh
