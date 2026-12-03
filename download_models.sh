#!/usr/bin/env bash
# Descarga los modelos desde HuggingFace con huggingface-cli (usa Xet via hf_xet,
# compatible con huggingface_hub <1.0). Fallback a LFS plano si Xet falla.
set -euo pipefail

# dl <repo> <ruta_en_repo> <dir_destino> <nombre_destino>
dl() {
  echo ">>> $1 :: $2"
  huggingface-cli download "$1" "$2" --local-dir /tmp/hf \
    || HF_HUB_DISABLE_XET=1 huggingface-cli download "$1" "$2" --local-dir /tmp/hf
  mkdir -p "$3"
  mv "/tmp/hf/$2" "$3/$4"
}

# --- VIDEO (LTX-2.5, distilled, ComfyUI int8-convrot files) ---
# comfyicu/LTX-2.5 is an ungated copy of the gated Lightricks/LTX-2.5 (same paths and sizes), so the build needs no HF token.
dl comfyicu/LTX-2.5  diffusion_models/ltx-2.5-22b-distilled-transformer-comfy-int8-convrot.safetensors  /comfyui/models/diffusion_models       ltx-2.5-22b-distilled-transformer-comfy-int8-convrot.safetensors
dl comfyicu/LTX-2.5  text_encoders/gemma4-12b-with-proj-ltx-2.5-comfy-int8-convrot.safetensors           /comfyui/models/text_encoders          gemma4-12b-with-proj-ltx-2.5-comfy-int8-convrot.safetensors
dl comfyicu/LTX-2.5  vae/ltx-2.5-video-vae-bf16.safetensors                                                /comfyui/models/vae                    ltx-2.5-video-vae-bf16.safetensors
dl comfyicu/LTX-2.5  vae/ltx-2.5-audio-vae-bf16.safetensors                                                /comfyui/models/vae                    ltx-2.5-audio-vae-bf16.safetensors
dl comfyicu/LTX-2.5  latent_upscale_models/ltx-2.5-latent-spatial-upscaler-x2-bf16-1.0.safetensors         /comfyui/models/latent_upscale_models  ltx-2.5-latent-spatial-upscaler-x2-bf16-1.0.safetensors

# --- IMAGEN (Krea 2 turbo). El repo trae *_fp8_scaled; lo renombramos a *_fp8. ---
dl Comfy-Org/Krea-2      diffusion_models/krea2_turbo_fp8_scaled.safetensors                          /comfyui/models/unet                   krea2_turbo_fp8.safetensors
dl Comfy-Org/Krea-2      loras/krea2_turbo_lora_rank_64_bf16.safetensors                              /comfyui/models/loras                  krea2_turbo_lora_rank_64_bf16.safetensors
dl Comfy-Org/Krea-2      text_encoders/qwen3vl_4b_fp8_scaled.safetensors                              /comfyui/models/text_encoders          qwen3vl_4b_fp8_scaled.safetensors
dl Comfy-Org/Krea-2      vae/qwen_image_vae.safetensors                                               /comfyui/models/vae                    qwen_image_vae.safetensors

rm -rf /tmp/hf
echo ">>> Todos los modelos descargados."
ls -la /comfyui/models/unet /comfyui/models/diffusion_models /comfyui/models/text_encoders /comfyui/models/vae /comfyui/models/loras
