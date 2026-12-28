# /// script
# requires-python = ">=3.11,<3.12"
# dependencies = ["torch==2.16.0", "transformers==5.14.1"]
# [tool.uv.sources]
# torch = [{ index = "pytorch-cpu", marker = "sys_platform == 'linux'" }]
# [[tool.uv.index]]
# name = "pytorch-cpu"
# url = "https://download.pytorch.org/whl/cpu"
# explicit = true
# ///
"""Encode [title, abstract] pairs using the final real token of SPECTER3-Large."""

import json
import sys
from pathlib import Path

import torch
from huggingface_hub import hf_hub_download
from tokenizers import Tokenizer
from transformers import AutoModel

torch.set_num_threads(min(torch.get_num_threads(), 4))
for filename in ("config.json", "tokenizer.json", "model.safetensors"):
    cached = hf_hub_download(
        "allenai/specter3-large", filename, revision="e148273569bf2a7ef471c5d2281985b51a19ac56"
    )
path = Path(cached).parent
tokenizer = Tokenizer.from_file(f"{path}/tokenizer.json")
tokenizer.no_padding()
tokenizer.enable_truncation(max_length=4096)
pad = tokenizer.token_to_id("<|endoftext|>")
tokens = []
for title, abstract in json.load(sys.stdin):
    text = "Title: " + title.strip()
    if abstract.strip():
        text += "\n\nAbstract: " + abstract.strip()
    ids = tokenizer.encode(text).ids
    if ids[-1] != pad:
        raise ValueError("Missing SPECTER3 end token")
    tokens.append(ids)

device = "mps" if torch.backends.mps.is_available() else "cpu"
model = AutoModel.from_pretrained(
    path, local_files_only=True, attn_implementation="sdpa", dtype=torch.bfloat16
).to(device).eval()
order = sorted(range(len(tokens)), key=lambda i: len(tokens[i]))
vectors = [None] * len(order)
with torch.inference_mode():
    for start in range(0, len(order), 4):
        indices = order[start:start + 4]
        batch = [tokens[i] for i in indices]
        lengths = torch.tensor([len(ids) for ids in batch], device=device)
        width = len(batch[-1])
        inputs = torch.tensor([ids + [pad] * (width - len(ids)) for ids in batch], device=device)
        # The last real token has the same ID as padding. Mask by length.
        mask = (torch.arange(width, device=device) < lengths[:, None]).long()
        hidden = model(input_ids=inputs, attention_mask=mask, use_cache=False).last_hidden_state
        last = hidden[torch.arange(len(batch), device=device), lengths - 1].float().cpu()
        for index, vector in zip(indices, torch.nn.functional.normalize(last).tolist()):
            vectors[index] = vector
json.dump(vectors, sys.stdout, allow_nan=False)
