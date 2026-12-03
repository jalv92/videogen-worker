# ComfyUI serverless worker for RunPod: video with LTX-2.5 (text, image and first-last-frame to video).
# Modelos horneados -> funciona con GPUs de todo el mundo, sin descargar en cada arranque.
#
# La imagen base tiene DOS entornos python; ComfyUI corre en /opt/venv (PATH lo
# prioriza) con torch 2.11+cu128 (sm_120 para RTX 5090), transformers 4.57.6 y
# huggingface_hub 0.36.2 -> ya sano. Solo actualizamos el CODIGO de ComfyUI a
# master (para el tipo CLIP 'krea2') y horneamos nodos+modelos, SIN romper /opt/venv.
FROM runpod/worker-comfyui:5.8.6-base-cuda12.8.1

# Libs de sistema para KJNodes (opencv) + git.
RUN apt-get update && apt-get install -y --no-install-recommends libgl1 libglib2.0-0 git \
 && rm -rf /var/lib/apt/lists/*

# transformers 4.57.6 EXIGE huggingface_hub<1.0 (con >=1.0 'import transformers' aborta).
# torch is pinned to the version already in /opt/venv so no requirement (comfy-kitchen, comfy-aimdo) can swap the cu128 build.
RUN printf 'transformers==4.57.6\nhuggingface_hub>=0.34,<1.0\nnumpy<2\n' > /tmp/constraints.txt \
 && python -c "import torch,torchvision,torchaudio;print('torch=='+torch.__version__);print('torchvision=='+torchvision.__version__);print('torchaudio=='+torchaudio.__version__)" >> /tmp/constraints.txt \
 && cat /tmp/constraints.txt

# 1) ComfyUI -> master (para 'krea2'). torch se FILTRA de requirements para
#    conservar el 2.11+cu128 (sm_120) de /opt/venv. Constraints evitan que
#    transformers/hub se muevan a versiones que rompen el import.
RUN cd /comfyui \
 && git fetch --depth 1 origin master \
 && git checkout -f master \
 && git reset --hard origin/master \
 && grep -viE '^(torch|torchvision|torchaudio)([=<>~!; ]|$)' requirements.txt > /tmp/reqs.txt \
 && pip install --no-cache-dir -r /tmp/reqs.txt -c /tmp/constraints.txt

# 2) No custom nodes: every LTX-2.5 node is in the ComfyUI core.

# 3) hf_xet (para descargas Xet) + re-fijar el conjunto critico en /opt/venv.
RUN pip install --no-cache-dir "huggingface_hub[hf_xet]>=0.34,<1.0" "transformers==4.57.6" "numpy<2"

# 4) TEST DE HUMO build-safe (sin GPU): NO usa get_arch_list (que da [] sin GPU).
#    Verifica que torch sigue en cu128>=2.7 (=> tiene kernels sm_120), que hub
#    sigue en 0.x y transformers importa, y que el core trae soporte krea2.
RUN python -c "import torch; print('torch', torch.__version__, 'cuda', torch.version.cuda); assert torch.version.cuda=='12.8', 'torch no cu128: '+str(torch.version.cuda); v=tuple(int(x) for x in torch.__version__.split('+')[0].split('.')[:2]); assert v>=(2,7), 'torch<2.7: '+torch.__version__"
RUN python -c "import huggingface_hub as h; assert int(h.__version__.split('.')[0])==0, 'hub 1.x: '+h.__version__; import transformers as t; print('OK transformers', t.__version__, 'hub', h.__version__)"
# LTX-2.5 nodes (first/last-frame guides and the dual CFG guider) are in the core.
RUN grep -q 'node_id="LTXVDualCFGGuider"' /comfyui/comfy_extras/nodes_lt.py && grep -q 'node_id="LTXVAddGuide"' /comfyui/comfy_extras/nodes_lt.py && echo "OK LTX-2.5 nodes"
# Carga TODOS los nodos del core en CPU y sale: si algun nodo o
# dependencia no importa, el build falla aqui (barato) en vez del worker (caro).
RUN cd /comfyui && python main.py --cpu --quick-test-for-ci

# 5) No models in the image (RunPod's GitHub builds allow 30 minutes): link_models.sh takes them from the
#    endpoint's cached model, or downloads them, when the worker starts.
COPY link_models.sh /link_models.sh
RUN chmod +x /link_models.sh && bash -n /link_models.sh
CMD ["/link_models.sh"]
