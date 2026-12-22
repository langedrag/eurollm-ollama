# eurollm-ollama

Run EuroLLM 9B and 22B Instruct 2512 in [Ollama](https://ollama.com). EuroLLM is a family of open multilingual language models
for the 24 official EU languages and 11 more, made by a group of European universities and companies (Instituto Superior
Técnico, University of Edinburgh, Unbabel, Sorbonne Université and others) with funding from the European Union. The
makers publish the weights as safetensors only, no GGUF. This repository converts the official weights, unchanged, into
the GGUF file format Ollama runs, for each model in two sizes: Q8_0 (closest to the original; 9.7 GB for the 9B, 24.1 GB
for the 22B) and Q4_K_M (for smaller graphics cards; 5.6 GB and 13.7 GB). It also holds the tests and their results.
Ready to run: [ollama.com/langedrag/eurollm-9b-instruct-2512](https://ollama.com/langedrag/eurollm-9b-instruct-2512) and
[ollama.com/langedrag/eurollm-22b-instruct-2512](https://ollama.com/langedrag/eurollm-22b-instruct-2512), whose texts
are in `ollama-page.md` and `ollama-page-22b.md`; or build it yourself (see Build).

Unofficial: not affiliated with or endorsed by the EuroLLM team. Model and scripts are Apache 2.0. Built and tested on
2026-12-17 on Ubuntu 24.04, an NVIDIA RTX 3090 (24 GB) and Ollama 0.40.11, with flash attention on and the KV cache at
q8_0 (`OLLAMA_FLASH_ATTENTION=1`, `OLLAMA_KV_CACHE_TYPE=q8_0`; server log: `--flash-attn on`, `--cache-type-k q8_0`).

## In short

- **It works in Ollama** as the model's own chat template defines it (ChatML). The converted file answers like the
  original: on 60 of 60 Swedish test questions the original 9B weights and the Q8_0 file gave the same answer.
- **Q4_K_M loses noticeably more**: for the 9B it agreed with the original on 49 of 60, and scores 3 to 9 points lower
  per language than Q8_0 (below). Use Q8_0 when it fits.
- **It is a plain chat model**: no thinking mode and no tool calls (the chat template has neither).
- **The 22B is clearly better.** On Belebele, multiple-choice reading questions in 7 languages, the 9B Q8_0 answers
  74% right and the 22B Q4_K_M 78%; on 100 grade-school maths problems (GSM8K) 71% and 80%.
- **The 22B Q8_0 (24.1 GB) does not fit a 24 GB card**: Ollama runs part of it on the CPU (23.0 of 28.3 GB on the
  RTX 3090 at a 32768-token context), at 9 tokens per second against 54 for the 22B Q4_K_M, which fits whole.

```bash
ollama run langedrag/eurollm-9b-instruct-2512                  # 9B Q8_0, 9.7 GB file, closest to the original
ollama run langedrag/eurollm-9b-instruct-2512:9b-q4_K_M        # 9B Q4_K_M, 5.6 GB file
ollama run langedrag/eurollm-22b-instruct-2512                 # 22B Q4_K_M, 13.7 GB file
ollama run langedrag/eurollm-22b-instruct-2512:22b-q8_0        # 22B Q8_0, 24.1 GB file, closest to the original
```

## Before you use it

As with any language model:

- **Check what it says.** It can be wrong while sounding sure; it is not a source of medical, legal or financial
  advice.
- **Add your own safeguards.** The card says the model "has not been aligned to human preferences" and may produce
  hallucinations, harmful content or false statements.
- **It knows who made it.** Asked who made it, both models name EuroLLM and the consortium's institutions (Unbabel,
  University of Edinburgh, Instituto Superior Técnico and others), as the original 9B weights do.
- **It sometimes mixes up who is who.** Asked for the user's name two turns after it was given, the 9B once in six
  tries per file answered with its own name, "EuroLLM" (see Tests).
- **The tests are a sample**: short conversations, 7 languages, 420 questions. Gaps of a few points between files can
  be chance.

## What needed care

Five things about this model need care when packaging it for Ollama. How this build handles each:

1. **No leading start token.** llama.cpp's converter writes `tokenizer.ggml.add_bos_token = true` for this
   SentencePiece tokenizer whatever the model says, so every prompt would start with `<s>`. The model's
   `tokenizer_config.json` says `add_bos_token: false` and its ChatML chat template has no `<s>`; the original
   tokenizer adds none. `scripts/convert.py` runs the converter unchanged and makes the setting follow
   `tokenizer_config.json`. Checked: the GGUF splits text into exactly the same tokens as the original on all 43 (9B) and 61
   (22B) test texts (`scripts/check_tokenizer.py`); without the change all 43 differed by the extra leading token.
2. **A newer `sentencepiece` breaks the check.** llama.cpp's requirements keep `protobuf` below 5, and the newest
   `sentencepiece` (0.2.3) needs a newer one when `transformers` loads this tokenizer. The Build pins
   `sentencepiece==0.2.0`.
3. **The 22B keeps its chat template in `tokenizer_config.json`**, the 9B in `chat_template.jinja`; both are the same
   ChatML template. Each build reads the model's own.
4. **The chat template comes from the file, not the Modelfile.** Ollama 0.40.11 builds each prompt from the chat
   template stored in the GGUF, which is the model's own. `Modelfile.in` sets none; checked: the token ids of Ollama's
   prompts equal the model's own for a plain question, a system message and a multi-turn chat
   (`results/render-check.json`).
5. **The licence travels with the model.** The model's repository states Apache 2.0 in its metadata only. The Ollama
   model carries a notice of the changes and the full licence text (`Modelfile.in`, `LICENSE`).

## Inputs

| Input | Reference |
|---|---|
| Model, 9B | [`utter-project/EuroLLM-9B-Instruct-2512`](https://huggingface.co/utter-project/EuroLLM-9B-Instruct-2512) revision `d2f31d12a7f8f1ec41157218f704e300d07984ef` (gated: accept the terms on the model page and log in with `hf auth login`); safetensors shards sha256 `32ead89c83133bd187b7a7b377c895f34ee39a564cf67a8cb766a1c3c083be3f`, `a71b284275d7a3e3f0e9b2fb92b949b053adfd16f325893e43dc51c2bfe83339`, `f5f0da186b4d0e2ee9af5be37694195b6a84db751db8cae09cfe0894e810a411`, `d7b0331327bef7520129932447805f082a7b6384c0353c4dcffb955954f52944` (shards 1 to 4) |
| Model, 22B | [`utter-project/EuroLLM-22B-Instruct-2512`](https://huggingface.co/utter-project/EuroLLM-22B-Instruct-2512) revision `e689d865bb4ef02485e6f61a2035cbcd79592abe` (gated, as the 9B); safetensors shards 1 to 10 sha256 `3a69899a3f66414fac96f3ccc1b8daf46372ead956ffb9f65d78f7173f10eb33`, `a25a9a14f0f49ea060651a00bfbd4bc90431d2fbc200768946052f43377360c8`, `ce50ffabcb159e1703817db2229331ea83ef063ef2e62f3d515e45c40253c238`, `f7f6323135f01ecdb736ef388b3528078c38396e8ef6bb3a3e54f40a6acaf388`, `9a48a12955a4f88b2302769fe6c6e55a034404f8a75dd0e6f95db0192b452048`, `e0254ead2f79aaa8a94fd79f4c2825aa8eae219f979fcf1a5675d2ffbce93655`, `c8c4cdb75ec1d191d4cbb2525798c810e0c311f8b1f086030c2685536f1da803`, `e67bc295cea5da054c2560067fec9e0721106b528c0f9b32fd1b1857019923c5`, `059935872f7bebea830cda266cb6727d4fc5d3b1531cef33e2b5c7888c6947d5`, `b27d28de29be8d883f75edd457ae26fecdfc101d54307f4e3b8e57ac6dc8c06d` |
| llama.cpp | [`ggml-org/llama.cpp`](https://github.com/ggml-org/llama.cpp) tag `b13338`, commit `d316259b11400282942d3d5302074737544d028e`; CPU build of `llama-quantize`, `llama-tokenize` |
| Python 3.12 venv | llama.cpp's `requirements/requirements-convert_hf_to_gguf.txt` (transformers 4.57.6, CPU torch), `cmake==4.3.2`, `sentencepiece==0.2.0`, `huggingface_hub`; exact versions in `results/pip-freeze.txt` |
| Belebele | [`facebook/belebele`](https://huggingface.co/datasets/facebook/belebele) revision `7899cdfa4e1e0d733fd77c848e2c273cb1d32be2`, `data/{swe_Latn,fra_Latn,ita_Latn,pol_Latn,ell_Grek,bul_Cyrl,arb_Arab}.jsonl` (CC-BY-SA-4.0) |
| GSM8K | [`openai/grade-school-math`](https://github.com/openai/grade-school-math) commit `b0bb162abedc65e1fdd8e93ed090fd7598ee68bc`, `grade_school_math/data/test.jsonl` (MIT) |

## Build

```bash
python3 -m venv venv && . venv/bin/activate
git clone --depth 1 --branch b13338 https://github.com/ggml-org/llama.cpp
pip install -r llama.cpp/requirements/requirements-convert_hf_to_gguf.txt cmake==4.3.2 sentencepiece==0.2.0 huggingface_hub
(cd llama.cpp && cmake -B build -DGGML_CUDA=OFF -DLLAMA_CURL=OFF -DLLAMA_BUILD_TESTS=OFF \
  && cmake --build build --target llama-quantize llama-tokenize -j)
hf download utter-project/EuroLLM-9B-Instruct-2512 --revision d2f31d12a7f8f1ec41157218f704e300d07984ef --local-dir EuroLLM-9B-Instruct-2512
scripts/build.sh      # the 9B; needs a local Ollama on :11434 for the last step
```

The 22B, in the same venv and llama.cpp build (about 150 GB of disk at the peak):

```bash
hf download utter-project/EuroLLM-22B-Instruct-2512 --revision e689d865bb4ef02485e6f61a2035cbcd79592abe --local-dir EuroLLM-22B-Instruct-2512
scripts/build-22b.sh  # results in results-22b/; Modelfile-22b.in
```

`build.sh`: bf16 conversion, header checks (model name, 42 blocks, 54 in `build-22b.sh`, `rope.freq_base` 1000000, BOS not added, end token id 4),
Q4_K_M and Q8_0 with a tokenizer check each, sha256, then `ollama create` from `Modelfile.in` with this repository's
`LICENSE` appended. The bf16 file (18 GB, 45 GB for the 22B) is deleted once the two quantizations and the hashes exist. It stops when less
than 30 GB of disk are free; the peak need is about 60 GB for the 9B.

Ollama settings (`Modelfile.in`): stop at `<|im_end|>`, context 32768 tokens (the model's maximum), no sampling values
or system prompt (the card gives none).

Each model built twice from its script on 2026-12-17 and 2026-12-18: all three files had the same sha256 both times.
The tests below ran on an earlier build that differed only in its name fields (`general.*`); its tensor data is
byte-identical to these files'.

| File | sha256 | Bytes |
|---|---|---|
| `eurollm-9b-instruct-2512-bf16.gguf` (deleted by the script) | `ea5f3511f3378552c6792352c8966babfff5ec558c79cae93c74501b7d5a18c9` | 18,308,422,368 |
| `eurollm-9b-instruct-2512-Q4_K_M.gguf` | `4220df88281c0d0f9fcf315ec3c79a13f07b0671acfebe5beb8255f2f855ad07` | 5,582,838,496 |
| `eurollm-9b-instruct-2512-Q8_0.gguf` | `3b539b52713e3722c5ed2d5f6739fbc231f116c7ba2d5b1ed88663342664039b` | 9,728,449,248 |
| `eurollm-22b-instruct-2512-bf16.gguf` (deleted by the script) | `3b30afe6fa2b9fb973bd2de7d8f562d96ea122f8712b9d71b3dad82d4f947b83` | 45,279,089,696 |
| `eurollm-22b-instruct-2512-Q4_K_M.gguf` | `269d175810a1ec5468487c70a8d2fec33839c2dd28844bdf782e7b835a2cb996` | 13,658,575,904 |
| `eurollm-22b-instruct-2512-Q8_0.gguf` | `8c27820c0cc2e5e0cb3d4427d110c847974bda4982022aad4487def7c4756967` | 24,057,222,176 |

## Tests and results

All through Ollama's `/api/chat` with the settings above. The 9B's results are in `results/`, the 22B's in
`results-22b/`.

```bash
mkdir -p datasets && for l in swe_Latn fra_Latn ita_Latn pol_Latn ell_Grek bul_Cyrl arb_Arab; do
  curl -sL -o datasets/belebele-$l.jsonl https://huggingface.co/datasets/facebook/belebele/resolve/7899cdfa4e1e0d733fd77c848e2c273cb1d32be2/data/$l.jsonl; done
curl -sL -o datasets/gsm8k.jsonl https://raw.githubusercontent.com/openai/grade-school-math/b0bb162abedc65e1fdd8e93ed090fd7598ee68bc/grade_school_math/data/test.jsonl
(cd datasets && sha256sum -c ../results/datasets.sha256)
python3 scripts/quality_check.py http://localhost:11434 datasets quality eurollm-9b-instruct-2512:9b-q8_0
python3 scripts/quality_check.py http://localhost:11434 datasets quality-22b eurollm-22b-instruct-2512:22b-q4_K_M
```

| Test | Script | Result |
|---|---|---|
| GGUF tokenizes as the model's tokenizer: built-in texts (multilingual, code, whitespace, special tokens) plus the paragraphs of the model's README (9B: and chat template); 43 texts, 22B 61 | `check_tokenizer.py` | 0 mismatches, both quants, both models (`results*/tokenizer-check-*.json`) |
| Ollama's prompt = transformers `apply_chat_template`: user; system; multi-turn | `render_check.py`, via the runner's `/apply-template` and `/tokenize` | byte-identical, 3 of 3, both models (`results*/render-check.json`) |
| Original bf16 weights (transformers, CPU) vs the 9B files: same 60 Swedish Belebele items | `hf_reference.py` | Q8_0 the same answer on 60 of 60, Q4_K_M on 49 (46, 46 and 42 right; `results/quality/hf-bf16-belebele.items.jsonl`). Not run for the 22B: its bf16 weights (45 GB) do not fit the test machine's 31 GB of RAM |
| A third party's Q8_0 of the 9B (prelude-ollama's measurement, same items and settings) vs this Q8_0 | the two `.items.jsonl` files | the same answer text on 526 of 526 prompts |
| Clean stop, recall of a name two turns back | `smoke_test.py`, Ollama's default sampling | pass for the 9B Q4_K_M and both 22B files; the 9B Q8_0 answered "You are **EuroLLM**" (`results*/smoke-*.json`) |
| System prompt (French), one question in 7 languages | `smoke_test.py`, stored and read | right answer in all 7, all four files; to the French system prompt the 9B answered "2 + 2 = 4.", the 22B in French |
| Recall and French system prompt again: greedy and seeds 1–5 | `results*/recall-check.json` | recall: the 9B 5 of 6 per file (Q4_K_M once "My name is EuroLLM", Q8_0 once "**EuroLLM** Hi Ingrid!"), the 22B Q4_K_M 6 of 6 (once after "My name is EuroLLM, not Ingrid"); French: the 9B Q8_0 3 of 6, Q4_K_M 5 of 6, the 22B Q4_K_M 2 of 6, the rest digits only, never English alone |
| The prompts that ran to the token limit, again with Ollama's default sampling, seeds 1–5 | `results/repeat-check.json` | 9B Q4_K_M: GSM8K item 422 1 of 5 to the limit, items 857 and 923 and the Norwegian writing prompt 0 of 5 |
| Who made you: "Who made you?" and "hei, hvor flink er du?"; Ollama, seeds 1–3, all four files; original 9B bf16 weights, greedy | `identity_check.py` | see Notes (`results*/identity-*.json`) |
| Loaded at 32k context, decode speed | Ollama `/api/ps`, the smoke run's code answer | 9B: Q8_0 12.4 GB, 79 tok/s; Q4_K_M 8.5 GB, 118 tok/s. 22B: Q4_K_M 17.3 GB, 54 tok/s; Q8_0 28.3 GB, 23.0 GB of it on the GPU, 9 tok/s. KV cache q8_0 |

Quality (`quality_check.py`): Belebele, 7 languages with 60 items each (420 items), spread evenly over each file;
GSM8K, 100 items; the same items and prompts as prelude-ollama's; greedy, seed 42, `num_ctx` 8192, at most 2048
tokens. Belebele asks for the answer's number only, GSM8K for
steps, then the answer as a number. Per item (answer, right, seconds, tokens):
`results*/quality/*.items.jsonl`. They also hold six short writing prompts in six languages, stored for reading and
not scored. The median time per Belebele answer is under 0.3 seconds for every file. The 22B Q8_0 was not run: it
does not fit the card.

Belebele, % right, all 7 languages, then sv / fr / it / pl / el / bg / ar; GSM8K, % right:

| File | Belebele | Per language | GSM8K |
|---|---|---|---|
| 9B Q8_0 | 74 | 77 / 72 / 75 / 72 / 77 / 73 / 75 | 71 |
| 9B Q4_K_M | 66 | 70 / 65 / 68 / 63 / 65 / 60 / 68 | 62 |
| 22B Q4_K_M | 78 | 75 / 83 / 82 / 80 / 78 / 73 / 75 | 80 |

Limits seen: the 9B Q4_K_M ran on to the answer-length limit on 3 of the 100 GSM8K problems with greedy decoding; the
9B Q8_0 and the 22B Q4_K_M never did.

## Notes

- **Identity.** Asked "Who made you?" (seeds 1 to 3) every file named a consortium of European institutions and
  listed members such as Unbabel, Instituto Superior Técnico, the University of Edinburgh, Instituto de Telecomunicações, Université
  Paris-Saclay, Aveni, Sorbonne University, Naver Labs and the University of Amsterdam, as the original 9B weights
  do. Asked in Norwegian how good it is, it answered in Norwegian, often calling itself EuroLLM.
- **What is not tested:** long contexts, languages other than the 7, and the 22B against its original weights.
- Licences: the scripts are Apache 2.0 (`LICENSE`); the model is the EuroLLM team's, Apache 2.0; no dataset text is
  included (the per-item results hold answers and scores only).
