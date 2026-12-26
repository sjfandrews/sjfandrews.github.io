# /// script
# requires-python = ">=3.11,<3.12"
# dependencies = [
#   "torch==2.16.0", "transformers==4.51.3", "adapters==1.2.0", "numpy==2.4.6",
# ]
# [tool.uv.sources]
# torch = [{ index = "pytorch-cpu", marker = "sys_platform == 'linux'" }]
# [[tool.uv.index]]
# name = "pytorch-cpu"
# url = "https://download.pytorch.org/whl/cpu"
# explicit = true
# ///
"""Encode a JSON batch of [title, abstract] pairs with the SPECTER2 proximity adapter."""

import json
import sys

import torch
from adapters import AutoAdapterModel
from huggingface_hub import snapshot_download
from transformers import AutoTokenizer

torch.set_num_threads(min(torch.get_num_threads(), 5))
base = snapshot_download("allenai/specter2_base", revision="3447645e1def9117997203454fa4495937bfbd83")
adapter = snapshot_download("allenai/specter2", revision="2081559630a80fc5851d8f798a05ba81e9468089")
tokenizer = AutoTokenizer.from_pretrained(base)
model = AutoAdapterModel.from_pretrained(base)
name = model.load_adapter(adapter, set_active=True)
if not model.active_adapters or name not in model.active_adapters.flatten():
    raise RuntimeError("SPECTER2 proximity adapter did not activate")
model.eval()

texts = [title + tokenizer.sep_token + abstract for title, abstract in json.load(sys.stdin)]
vectors = []
with torch.inference_mode():
    for start in range(0, len(texts), 4):
        batch = tokenizer(texts[start:start + 4], padding=True, truncation=True, max_length=512,
                          return_tensors="pt", return_token_type_ids=False)
        cls = model(**batch).last_hidden_state[:, 0]
        vectors.extend(torch.nn.functional.normalize(cls).tolist())
json.dump(vectors, sys.stdout, allow_nan=False)
