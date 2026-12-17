<!-- The text of ollama.com/langedrag/eurollm-9b-instruct-2512: the description field, then the readme, pasted as is. -->

## Short description (one line)

Unofficial package of EuroLLM 9B Instruct 2512: a 9B open model for the 24 official EU languages and 11 more.

## Readme

**Unofficial.** This is an Ollama package of [EuroLLM 9B Instruct 2512](https://huggingface.co/utter-project/EuroLLM-9B-Instruct-2512). It is not made or endorsed by the EuroLLM team. If they publish an official Ollama version, this page will point to it.

EuroLLM is a family of open language models for the 24 official EU languages and 11 more. It is made by a group of European universities and companies (Instituto Superior Técnico, University of Edinburgh, Unbabel, Sorbonne Université and others) with funding from the European Union. A larger model, 22B, is at [langedrag/eurollm-22b-instruct-2512](https://ollama.com/langedrag/eurollm-22b-instruct-2512).

```
ollama run langedrag/eurollm-9b-instruct-2512                 # Q8_0, 9.7 GB file, closest to the original
ollama run langedrag/eurollm-9b-instruct-2512:9b-q4_K_M       # Q4_K_M, 5.6 GB file, for smaller graphics cards
```

### What this package is

- **Source:** the official weights, `utter-project/EuroLLM-9B-Instruct-2512` revision `d2f31d12`. Licence: Apache 2.0, with the full text included.
- **Changed:** the weights were converted to GGUF and quantized to Q8_0 and Q4_K_M. The converter's setting to start every prompt with a start token was set to the model's own (none), and the result was checked to split text exactly like the original tokenizer.
- **Not changed:** there was no extra training. The chat template is the model's own. It is a plain chat model: no thinking mode and no tool calls.
- **Settings:** context 32,768 tokens, the model's maximum, and a stop at `<|im_end|>`. There are no sampling values and no system prompt, because the model card gives none.

### Tests

Tested on 2026-12-17 with Ollama 0.40.11 on an RTX 3090 (24 GB).

- On 60 Swedish test questions, the original weights and the Q8_0 file gave the same answer on all 60, the Q4_K_M file on 49. Use Q8_0 when it fits.
- On Belebele (reading questions in 7 languages, 420 items), Q8_0 got 74% right and Q4_K_M 66%. On 100 grade-school maths problems (GSM8K): 71% and 62%.
- Memory at 32K context, measured with the KV cache at q8_0: 12.4 GB (Q8_0) and 8.5 GB (Q4_K_M). Ollama's default settings need more.

The method, scripts and every result are at [github.com/langedrag/eurollm-ollama](https://github.com/langedrag/eurollm-ollama).

### Before you use it

As with any language model:

- **It is not tuned to human preferences.** The model card says so, and that it may produce hallucinations, harmful content or false statements. Add your own safeguards.
- **Check what it says.** It can be wrong while sounding sure. It is not a source of medical, legal or financial advice.
- **It sometimes mixes up who is who.** Asked for the user's name two turns after it was given, it once in six tries answered with its own name, "EuroLLM".

Questions or problems: [GitHub issues](https://github.com/langedrag/eurollm-ollama/issues).
