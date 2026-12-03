#!/usr/bin/env bash
# Downloads the models from Hugging Face with huggingface-cli (Xet via hf_xet, works with huggingface_hub <1.0).
# Files download in parallel: RunPod's GitHub builds give the whole docker build 30 minutes.
set -euo pipefail

# dl <repo> <path in repo> <destination dir> <destination name>
dl() {
  local tmp="/tmp/hf/$(basename "$2")"
  huggingface-cli download "$1" "$2" --local-dir "$tmp" \
    || HF_HUB_DISABLE_XET=1 huggingface-cli download "$1" "$2" --local-dir "$tmp"
  mkdir -p "$3"
  mv "$tmp/$2" "$3/$4"
  echo ">>> done $2"
}

# --- VIDEO (LTX-2.5, distilled, ComfyUI int8-convrot files) ---
# comfyicu/LTX-2.5 is an ungated copy of the gated Lightricks/LTX-2.5 (same paths and sizes), so the build needs no HF token.
# Krea 2 (images) was removed on 2026-12-02: the workspace makes images with OpenAI only since 2026-09-28.
R=comfyicu/LTX-2.5
pids=()
dl $R diffusion_models/ltx-2.5-22b-distilled-transformer-comfy-int8-convrot.safetensors /comfyui/models/diffusion_models ltx-2.5-22b-distilled-transformer-comfy-int8-convrot.safetensors & pids+=($!)
dl $R text_encoders/gemma4-12b-with-proj-ltx-2.5-comfy-int8-convrot.safetensors /comfyui/models/text_encoders gemma4-12b-with-proj-ltx-2.5-comfy-int8-convrot.safetensors & pids+=($!)
dl $R vae/ltx-2.5-video-vae-bf16.safetensors /comfyui/models/vae ltx-2.5-video-vae-bf16.safetensors & pids+=($!)
dl $R vae/ltx-2.5-audio-vae-bf16.safetensors /comfyui/models/vae ltx-2.5-audio-vae-bf16.safetensors & pids+=($!)
dl $R latent_upscale_models/ltx-2.5-latent-spatial-upscaler-x2-bf16-1.0.safetensors /comfyui/models/latent_upscale_models ltx-2.5-latent-spatial-upscaler-x2-bf16-1.0.safetensors & pids+=($!)
for p in "${pids[@]}"; do wait "$p"; done

rm -rf /tmp/hf
echo ">>> All models downloaded."
ls -la /comfyui/models/diffusion_models /comfyui/models/text_encoders /comfyui/models/vae /comfyui/models/latent_upscale_models
