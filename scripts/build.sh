#!/bin/bash
# Builds the EuroLLM 9B Instruct 2512 GGUFs and Ollama models. CPU only.
# Run in the work folder (EuroLLM-9B-Instruct-2512/, llama.cpp/ with llama-quantize and llama-tokenize built, venv/):
#   scripts/build.sh > build.log 2>&1
# Each step logs one line; a failed check stops the script (set -e).
set -euo pipefail
. venv/bin/activate
L=llama.cpp
OUT=eurollm-9b-instruct-2512
TAG=eurollm-9b-instruct-2512:9b
HF=EuroLLM-9B-Instruct-2512   # the download folder; the converter names the model after it (general.name)
log() { echo "$(date -Is) $*"; }
disk() { g=$(df --output=avail -BG . | tail -1 | tr -dc 0-9); [ "$g" -ge 30 ] || { log "STOP only ${g} GB free"; exit 1; }; log "${g} GB free"; }
mkdir -p results

log "1 convert bf16"; disk
python scripts/convert.py $L $HF --outtype bf16 --outfile $OUT-bf16.gguf > results/convert.log 2>&1
python $L/gguf-py/gguf/scripts/gguf_dump.py --no-tensors $OUT-bf16.gguf > results/gguf-header.txt
grep -q "general.name = 'EuroLLM 9B Instruct 2512'" results/gguf-header.txt
grep -q "llama.block_count = 42" results/gguf-header.txt
grep -q "llama.rope.freq_base = 1000000.0" results/gguf-header.txt
grep -q "tokenizer.ggml.add_bos_token = False" results/gguf-header.txt
grep -q "tokenizer.ggml.eos_token_id = 4" results/gguf-header.txt
log "header ok"

for q in Q4_K_M Q8_0; do
  log "2 quantize $q"; disk
  $L/build/bin/llama-quantize $OUT-bf16.gguf $OUT-$q.gguf $q > results/quantize-$q.log 2>&1
  python scripts/check_tokenizer.py $HF $OUT-$q.gguf $L/build/bin/llama-tokenize results/tokenizer-check-$q.json \
    $HF/README.md $HF/chat_template.jinja
done
sha256sum $OUT-*.gguf > results/sha256.txt
ls -l $OUT-*.gguf >> results/sha256.txt
rm $OUT-bf16.gguf   # 18 GB, only the source of the two quantizations; its hash stays in results/sha256.txt

for q in Q4_K_M Q8_0; do
  case $q in Q4_K_M) t=$TAG-q4_K_M ;; Q8_0) t=$TAG-q8_0 ;; esac
  log "3 ollama create $t"; disk
  sed "s|@GGUF@|$PWD/$OUT-$q.gguf|" Modelfile.in > Modelfile.$q
  { printf 'LICENSE """'; cat LICENSE; printf '"""\n'; } >> Modelfile.$q
  ollama create $t -f Modelfile.$q > results/create-$q.log 2>&1
  curl -s localhost:11434/api/show -d "{\"model\":\"$t\"}" > results/show-$q.json
  python -c "import json,sys; d=json.load(open('results/show-$q.json')); print('capabilities', d.get('capabilities'))"
done
log "done"; disk
