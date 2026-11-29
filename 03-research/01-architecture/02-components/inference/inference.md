---
doc_kind: candidate-research
scope: eposforge-pattern
maturity: draft
source_of_truth: no
---

# Inference — Implementation Catalog

> **Snapshot date:** 2026-07. Pricing, model availability, and
> privacy postures change frequently. Verify current details before
> committing.

Candidate Adapters for the Inference slot
([../../01-architecture/02-components/inference.md](../../01-architecture/02-components/inference.md)).
An Inference Adapter serves language-model (and related) inference
to Adapters that need it — primarily Dev Products and the Orchestrator.
Most factories install **multiple** Inference Adapters and pick per
request based on privacy and cost.

This catalog is **not exhaustive** and **not an endorsement**.

---

## How to read this catalog

Each entry includes (where known):

- **Type** — vendor API, local engine, hosted self-managed.
- **Cost tier** — free-OSS, consumer-paid, commercial.
- **Privacy posture** — `local`, `rented-compute`,
  `vendor-no-training`, or `vendor-default` (best-effort summary;
  verify with the vendor).
- **Capabilities** — context window, tool calling, vision,
  reasoning modes.
- **Notes** — anything notable for Adapter authors.

---

## Vendor APIs

### Anthropic (Claude)

- **Type:** vendor API.
- **Cost tier:** consumer-paid; commercial / enterprise tiers.
- **Privacy posture:** `vendor-no-training` on commercial /
  enterprise plans by default; consumer plans require opt-out.
- **Capabilities:** strong reasoning, large context, mature tool
  calling, prompt caching, vision.
- **Notes:** common default for the Orchestrator and for general-purpose
  Dev Product inference. Adapter consumes the Anthropic SDK; reads
  API key via Secrets & Key Management.

### OpenAI

- **Type:** vendor API.
- **Cost tier:** consumer-paid; commercial / enterprise tiers.
- **Privacy posture:** `vendor-no-training` on API by default;
  ChatGPT plans separate.
- **Capabilities:** broad model line-up (frontier reasoning, fast,
  vision); tool calling; structured outputs; assistants API.
- **Notes:** strong fit when the operator wants access to OpenAI's
  specific model capabilities or Codex-family workflows.

### xAI (Grok)

- **Type:** vendor API.
- **Cost tier:** consumer-paid.
- **Privacy posture:** `vendor-default` (verify current ToS); paid
  tiers generally do not train.
- **Capabilities:** real-time web search, large context, fast
  responses; useful for enrichment / research workloads.
- **Notes:** good fit for Dev Products doing data enrichment over
  current web content (e.g., job listing context, company research).

### Azure AI Foundry / Azure OpenAI

- **Type:** Microsoft-hosted frontier and partner model endpoints with
  enterprise controls.
- **Cost tier:** commercial.
- **Privacy posture:** `vendor-no-training` by contract for models sold
  directly by Azure (verify partner-model terms individually); data
  residency controls. Note that no-training is not zero-retention: by
  default, Azure OpenAI retains prompts and completions up to 30 days
  for abuse monitoring (with potential human review on flagged content;
  *Modified Abuse Monitoring* opt-out is gated and phasing out for
  newer models released from November 2026 onward), and payloads pass
  through platform content filtering.
- **Capabilities:** OpenAI model line-up (including `gpt-realtime`
  speech-to-speech), partner models, Voice Live / Azure Speech, plus
  Azure IAM, VNet integration, content filtering.
- **Notes:** appropriate when the operator needs Microsoft-stack
  alignment or Azure data-residency guarantees and accepts managed-API
  content inspection / abuse-monitoring terms.

---

## Local engines

### Ollama

- **Type:** local model runtime.
- **Cost tier:** free OSS.
- **Privacy posture:** `local` — never leaves the host.
- **Capabilities:** simple model pull / serve workflow, broad open-
  weight model support, OpenAI-compatible API surface.
- **Notes:** common choice for instances bootstrapping local
  inference quickly. Adapter exposes Ollama's HTTP API; declares
  `provider: local`.

### vLLM

- **Type:** high-throughput local inference engine.
- **Cost tier:** free OSS.
- **Privacy posture:** `local`.
- **Capabilities:** GPU-optimized batched inference, paged attention,
  large concurrent request volume.
- **Notes:** stronger fit than Ollama for instances running a
  dedicated inference server with multiple concurrent agents. Adapter
  exposes vLLM's OpenAI-compatible endpoint.

### llama.cpp

- **Type:** CPU- and GPU-capable local inference runtime.
- **Cost tier:** free OSS.
- **Privacy posture:** `local`.
- **Capabilities:** runs quantized models on modest hardware;
  embedded use cases.
- **Notes:** option for instances with constrained hardware budgets
  or edge deployments.

---

## Hosted self-managed engines

### Azure Container Apps (Serverless GPUs)

- **Type:** hosted self-managed — operator deploys an inference
  container (e.g. vLLM, Whisper, open speech/vision weights) on
  Consumption GPU workload profiles (NVIDIA T4 / A100).
- **Cost tier:** commercial; per-second GPU/vCPU/memory billing,
  scale-to-zero with $0 idle compute cost.
- **Privacy posture:** `rented-compute` — plain container compute
  inside the operator's Azure tenant and VNet under standard Customer
  Data / DPA terms; no prompt logging, no 30-day abuse-monitoring
  store, no platform content-filter inspection, and no third-party
  model vendor in the loop. Exposure is limited to cloud infrastructure
  residency and legal process; still must refuse `privacy: local`.
- **Capabilities:** elastic open-weight or fine-tuned GPU serving
  billed against Azure consumption/credits; cold-start latency makes
  scale-to-zero better suited to bursty/batch workloads than live
  conversation unless `minReplicas: 1` is kept warm.
- **Notes:** strong middle rung when a workload is too sensitive for
  managed Foundry APIs (`vendor-no-training`) yet does not justify
  owning physical `local` GPU hardware.

### Modal (GPU / serverless model host)

- **Type:** hosted self-managed — operator deploys the inference
  engine (e.g. vLLM) on Modal Functions / GPU capacity; Modal is the
  substrate, not a frontier model vendor.
- **Cost tier:** commercial; per-second GPU/CPU, scale-to-zero.
- **Privacy posture:** `rented-compute` (cloud container execution with
  no model-vendor layer or prompt training; confirm current ToS / data
  retention for the product surface used — Inference endpoints claim
  zero data retention for request payloads).
- **Capabilities:** fast cold starts via container/memory snapshots,
  elastic GPU serving without owning a fleet, wide GPU SKU selection;
  depends on the engine image for tool calling, context window, and
  streaming.
- **Notes:** weaker unique fit than using Modal for **Execution
  Sandbox** (see
  [../execution-sandbox/modal-sandboxes.md](../execution-sandbox/modal-sandboxes.md)).
  Prefer when the factory needs bursty self-hosted open-weight serving
  with fast cold starts and without local GPUs. Install as a
  **separate** Adapter from any Modal Sandbox Adapter; do not conflate
  the two slots. Still need a local engine Adapter for
  `privacy: local`.

---

## Mixed-provider posture

Factories typically install multiple Adapters across the privacy ladder:

- One **frontier vendor** Adapter (`vendor-no-training`, e.g.
  Anthropic / OpenAI / Azure AI Foundry) for general work and low-latency
  interactive endpoints.
- Optionally one **`rented-compute`** Adapter (Azure Container Apps
  Serverless GPUs / Modal) for sensitive open-weight or fine-tuned
  workloads that must avoid vendor prompt logging and abuse-monitoring
  retention without requiring dedicated on-prem GPUs.
- One **`local`** Adapter (Ollama / vLLM) for workloads that must never
  leave operator hardware (declared `privacy: local` in the Spec Input).

The Inference slot's contract requires that requests with declared
privacy posture are routed only to Adapters that can honor it —
the multi-Adapter posture is what makes this enforceable.

---

## Contribution

Open a PR adding new entries with the same fields. Prefer Adapters
with declared cost metering and explicit support for the slot's
privacy-routing contract.

