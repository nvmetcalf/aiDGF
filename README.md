# aiDGF
ai Driven Game Factory

Placeholder for a project where the human is the director and works with a project manager to produce 2D/2.5D/3D games.

# GameFactory — Rebuild Reference (models + engines)

> Goal: rebuild this box from bare Ubuntu + this file. Last verified: 2026-12-14.
> Two manual prerequisites ONLY: a HuggingFace token (https://huggingface.co/settings/tokens)
> and acceptance of the gated FLUX.2-klein-base-4B license on the repo page.
> Put the token in .secrets/hf_token (chmod 600) — NEVER in shell history.
>   export HF_TOKEN=$(cat .secrets/hf_token)

## Layout rules
- Root stays SHORT: /home/USER/GameFactory (Godot + Windows worktrees die on long paths).
- models/ = pure data, never renamed files, never edited. engines/ = self-contained dirs.
- ONE Python venv per engine stack (they conflict). Current venvs (engines/):
    venv-solstice : torch, transformers, safetensors, numpy, pillow, huggingface_hub
    venv-images   : torch (CUDA), diffusers, transformers, accelerate, peft, pillow
- Download via `hf download` (or git clone + `git lfs pull`). A plain git clone of an HF
  repo gives LFS POINTER files, not weights — most of last week's failures were this.
  Check: find models -type f -size -2k | grep -E 'safetensors|gguf|onnx'  must print nothing.
- Do NOT use ComfyUI (deleted 2026-12-13; diffusers + model-repo scripts only).
- Do NOT use ipex-llm (archived). B580 = llama.cpp Vulkan only (embed/rerank/VLM).

## Models  (run ./setup_models.sh from the GameFactory root)
| Folder | Repo | Notes |
|---|---|---|
| solstice-62m-pixel-art | ThalisAI/solstice-62m-pixel-art | whole repo; production ckpt d62-1211 |
| solstice-prism-140m | ThalisAI/solstice-prism-140m-t5gemma2b | -fp8 variant also fine (140MB) |
| solstice-tileset-lora | ThalisAI/solstice-tileset-lora | root file = d62-1211 adapter |
| sprite32 | danemarguglio/sprite32 | whole repo incl. hf_sample.py |
| flux-klein-4b | black-forest-labs/FLUX.2-klein-base-4B | GATED; accept license first |
| flux-2-klein-base-4b-text-encoder | same repo (text_encoder + tokenizer files) | shard names MUST match model.safetensors.index.json |
| flux2-vae | black-forest-labs/FLUX.2-vae | diffusers layout (diffusion_pytorch_model.safetensors) |
| pixel_spritesheet_4walk_small_lora_v1 | svntax-dev/... | v1=humanoids, 2750=non-humanoid edit+ref |
| flux-2-klein-4b-spritesheet-lora | fal/... | objects only; use flux-spritesheet-lora.safetensors |
| qwen3-vl-8b | unsloth/Qwen3-VL-8B-Instruct-GGUF | Q5_K_M + mmproj-F16 (mmproj MANDATORY) |
| qwen4-35b-a3b | unsloth/Qwen4-35B-A3B-GGUF | UD-Q8_K_XL + mtp-*.gguf + mmproj (all three) |
| (architect) | via `strata models` (Qwen3.8-Flash-Next Q8 pack) | Strata-managed; do not hf-download |
| acestep / stableaudio | ⚠ MANUAL: pin exact GGUF repos before trusting wipe | existing gguf files are the only record |

## Engines
| Folder | Source |
|---|---|
| strata | github.com/Niko1221/Strata install.sh; env STRATA_BF16_TC=1 STRATA_SELECT_SIMT=1; MTP on |
| llama-b12651-vulkan | llama.cpp GitHub release (ubuntu vulkan x64) → B580 services |
| llama-b12651-cuda  | same release (ubuntu cuda x64)   → workers when Strata stopped |
| Godot_v4.8-stable | godotengine GitHub release; PIN same version on all 3 machines |
| torch venvs | python3.12 venvs above; torch: pip --extra-index-url .../whl/cu130 |

## Verification (each = a real capability)
```bash
source engines/venv-solstice/bin/activate && cd models/solstice-62m-pixel-art
CUDA_VISIBLE_DEVICES="" OMP_NUM_THREADS=10 python generate.py pytorch/d62-1211/teacher.safetensors \
  --lora ../solstice-tileset-lora/tileset.safetensors --tileset "mossy stone" "dark wood" \
  --output ../../scratch/tileset-check --text-encoder prism-140m        # tileset joins = PASS
CUDA_VISIBLE_DEVICES="" OMP_NUM_THREADS=10 python showcase.py pytorch/d62-1211/student-20-step.safetensors \
  --prompts prompts/everyday-36.txt --out ../../scratch/baseline-36.png --text-encoder prism-140m
cd ../sprite32 && python hf_sample.py sprite32-1.1 --prompts "pixel art cow, side view" --n 4 --seed 1 --out cow.png
# Klein (needs 48GB free → stop Strata, or run on the 5080): scratch/sheet_test.py
# VLM critic: llama-server -m models/qwen3-vl-8b/Qwen3-VL-8B-Instruct-Q5_K_M.gguf \
#   --mmproj ...mmproj-F16.gguf --device Vulkan0
#   then POST one image; also POST one tool-call → assert message.tool_calls populated (Qwen XML trap)
```

## Windows 11 / RTX 5080 worker (media jobs)
1. Copy needed model FOLDERS to local C:\models first — do not load Klein over SMB
   (safetensors mmap over network shares is fragile; one-time copy at ~10s/GB). Outputs
   may be written straight back to the share (small PNGs).
2. Install: Python 3.12, Git for Windows, LongPathsEnabled=1, Defender exclusions for
   C:\models + repo dirs. venv = same packages as venv-images (torch cu130 on Blackwell).
3. sheet_test.py runs unchanged with --model C:\models\flux-klein-4b.

## Licences (ledger in LICENSES.md; needed for Steam AI disclosure)
Apache/MIT: solstice+prism+tileset+loras, sprite32, klein-base-4B, svntax, fal,
Qwen4/Qwen3-VL, ACE-Step. ⚠ svntax dataset derives CC-BY-4.0 (George Bailey /
OpenGameArt — attribution line). ⚠ stable-audio-3 licence: verify output terms.
NEVER for shipping outputs: Qwen-Image-2.1 (non-commercial), FLUX.2-dev/klein-9B/
FLUX.1-dev (non-commercial), xpixel-flux2 weights (CC-BY-SA).

## Disaster priority
1. state/factory.db + config/ (the only irreplaceable bytes on the box — keep in own git)
2. Projects/*/repo (git remote)   3. models.lock.yaml / engines.lock.yaml   4. models/ (re-downloadable)
