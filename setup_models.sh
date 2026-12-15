#!/usr/bin/env bash
# setup_models.sh — rebuild GameFactory models/ + engines/. Run from GameFactory root.
# Needs: export HF_TOKEN=$(cat .secrets/hf_token)  + FLUX.2-klein-base-4B license accepted.
set -euo pipefail
: "${HF_TOKEN:?export HF_TOKEN first (from .secrets/hf_token, never inline)}"
ROOT="$(pwd)"; mkdir -p models engines scratch tmp

dl() { local name="$1" repo="$2"; shift 2
  [ -d "models/$name" ] && { echo "-- skip $name"; return; }
  hf download "$repo" --local-dir "models/$name" "$@"; }

dl solstice-62m-pixel-art            ThalisAI/solstice-62m-pixel-art
dl solstice-prism-140m               ThalisAI/solstice-prism-140m-t5gemma2b
dl solstice-tileset-lora             ThalisAI/solstice-tileset-lora
dl sprite32                          danemarguglio/sprite32
dl flux-klein-4b                     black-forest-labs/FLUX.2-klein-base-4B   # GATED
dl pixel_spritesheet_4walk_small_lora_v1 svntax-dev/pixel_spritesheet_4walk_small_lora_v1
dl flux-2-klein-4b-spritesheet-lora  fal/flux-2-klein-4b-spritesheet-lora
dl qwen3-vl-8b                       unsloth/Qwen3-VL-8B-Instruct-GGUF  --include "*Q5_K_M*" "*mmproj-F16*"
dl qwen4-35b-a3b                     unsloth/Qwen4-35B-A3B-GGUF         --include "*UD-Q8_K_XL*" "*mtp-*" "*mmproj*"

# FLUX text-encoder + VAE + tokenizer: layouts drift; after pulling the klein repo,
# split to the working layout OR pull subfolders:
#   models/flux-2-klein-base-4b-text-encoder/  (shard names MUST match its index.json)
#   models/flux2-vae/                          (diffusers layout)
# ⚠ acestep/*.gguf + stableaudio/*.gguf: exact upstream repos never pinned —
#   back those two files up off-box BEFORE trusting this script. TODO pin.

LLAMA_VER=b12651   # verify current at https://github.com/ggml-org/llama.cpp/releases
for var in vulkan cuda; do
  d="engines/llama-${LLAMA_VER}-${var}"
  [ -d "$d" ] || { curl -L -o tmp/ll.zip "https://github.com/ggml-org/llama.cpp/releases/download/${LLAMA_VER}/llama-${LLAMA_VER}-bin-ubuntu-${var}-x64.zip" \
    && mkdir -p "$d" && unzip -q tmp/ll.zip -d "$d" && rm tmp/ll.zip; } || echo "!! asset name changed — check releases page"
done
[ -x engines/Godot_v4.8-stable_linux.x86_64 ] || { curl -L -o engines/Godot_v4.8-stable_linux.x86_64 \
  "https://github.com/godotengine/godot/releases/download/4.8-stable/Godot_v4.8-stable_linux.x86_64" && chmod +x engines/Godot_v4.8-stable_linux.x86_64; }
# Strata: curl -fsSL https://github.com/Niko1221/Strata/releases/latest/download/install.sh | sh   (verify repo path)

mkvenv() { local v="engines/$1"; shift; [ -d "$v" ] || python3 -m venv "$v"; "$v/bin/pip" -q install "$@"; }
mkvenv venv-solstice torch --extra-index-url https://download.pytorch.org/whl/cu130
engines/venv-solstice/bin/pip -q install transformers safetensors numpy pillow huggingface_hub
mkvenv venv-images   torch --extra-index-url https://download.pytorch.org/whl/cu130
engines/venv-images/bin/pip -q install diffusers transformers accelerate peft pillow numpy

echo "== pointer/LFS check (must print NOTHING) =="
find models -type f \( -name '*.safetensors' -o -name '*.gguf' -o -name '*.onnx' \) -size -100k -print
echo "== done. Run README Verification: tileset joins + 36-sprite baseline + tool-call probe =="
