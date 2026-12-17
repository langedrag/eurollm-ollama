"""Runs llama.cpp's convert_hf_to_gguf.py and makes tokenizer.ggml.add_bos_token follow the model's tokenizer_config.json.

Usage: convert.py <llama.cpp-dir> <convert_hf_to_gguf.py arguments...>   (the model directory is its first argument)
The converter's sentencepiece path writes add_bos_token = true whatever the model says, and llama.cpp then puts <s> before
every prompt; EuroLLM's tokenizer_config.json says add_bos_token false and its ChatML chat template has no <s>.
"""
import json
import runpy
import sys
from pathlib import Path

llama, model_dir = Path(sys.argv[1]), Path(sys.argv[2])
sys.path[0:0] = [str(llama), str(llama / "gguf-py")]  # as running the converter directly would
import gguf  # noqa: E402

want = json.loads((model_dir / "tokenizer_config.json").read_text(encoding="utf-8"))["add_bos_token"]
_add = gguf.GGUFWriter.add_add_bos_token
gguf.GGUFWriter.add_add_bos_token = lambda self, value: _add(self, want)
script = str(llama / "convert_hf_to_gguf.py")
sys.argv = [script] + sys.argv[2:]
runpy.run_path(script, run_name="__main__")
