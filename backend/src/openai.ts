import { ModelSelectionSchema, type ModelSelection } from "./schema.js";
import type { ScoredCandidate } from "./candidates.js";

// OpenAI's strict structured-output mode requires every key in
// "properties" to also appear in "required" — optionality is expressed by
// unioning the type (and enum) with "null" instead of omitting the key.
// Omitting non-required keys here causes a 400 invalid_json_schema error
// from the Responses API (confirmed against the live API while wiring up
// a real key: "'required' is required to be supplied and to be an array
// including every key in properties"). `ModelSelectionSchema` in
// schema.ts accepts null for these same fields to match.
const RESPONSE_SCHEMA = {
  type: "object",
  properties: {
    selectedCandidateId: { type: ["string", "null"] },
    category: {
      type: ["string", "null"],
      enum: ["history", "architecture", "strange", "dark", null],
    },
    truthLabel: {
      type: ["string", "null"],
      enum: ["verified", "disputed", "legend", null],
    },
    lookInstruction: { type: ["string", "null"] },
    title: { type: ["string", "null"] },
    story: { type: ["string", "null"] },
    whyItMatters: { type: ["string", "null"] },
    more: { type: ["string", "null"] },
    confidence: {
      type: ["string", "null"],
      enum: ["high", "medium", "low", null],
    },
  },
  required: [
    "selectedCandidateId",
    "category",
    "truthLabel",
    "lookInstruction",
    "title",
    "story",
    "whyItMatters",
    "more",
    "confidence",
  ],
  additionalProperties: false,
} as const;

const SYSTEM_PROMPT = `You are the ranking and writing engine for Notice, an app that shows a walker exactly one worthwhile thing to notice near them.

Rules you must follow exactly:
- You will be given a numbered list of candidates, each with an id, name, category, distance, and evidence text drawn from a cited source. Evidence is the ONLY thing you may treat as true.
- Select at most one candidate by its exact given id in "selectedCandidateId". If nothing is genuinely worth interrupting the user for, set "selectedCandidateId" to null and nothing else matters.
- Never invent a candidate id, never invent facts not present in the evidence, never invent a direction, distance, date, quotation, source, or source URL. You do not receive coordinates, distances in your output field, or URLs to write — those are attached by the server.
- Distinguish "verified" (evidence states it as established fact), "disputed" (evidence flags scholarly disagreement), and "legend" (evidence frames it as folklore/myth). Never present a legend as verified history.
- Write in approachable English for someone with no specialist historical knowledge. Do not sensationalize tragedy.
- "title" is a vivid human hook in at most two short sentences — a person, object, action, or consequence, never a bare place name plus dates.
- "whyItMatters" is at most two short sentences on why this matters.
- "lookInstruction" is a short second-person instruction like "Look across the river" — do not claim a precise left/right direction unless it is obviously supportable from the given bearing description.
- "more" is optional: a longer sourced elaboration (max ~90 seconds reading), still fully grounded in the evidence, omit it if the evidence does not support more detail.
- Output must conform exactly to the provided JSON schema. No prose outside the JSON.`;

export interface OpenAIRankerDeps {
  apiKey: string | undefined;
  model: string;
  fetchImpl?: typeof fetch;
}

export interface RankerRequestContext {
  interests: string[];
  desiredReadingSeconds: number;
  locale: string;
}

/**
 * Whether the configured model accepts `reasoning.effort`. Starts true
 * (optimistic) and flips to false for the rest of the process if the API
 * ever rejects it as unsupported — this keeps OPENAI_MODEL freely
 * configurable (per the brief: never hard-wire behavior to a specific
 * model) without silently eating a failed request's latency on every
 * single call for a non-reasoning model.
 */
let supportsReasoningEffort = true;

/**
 * Calls the OpenAI Responses API with a structured JSON schema. When no API
 * key is configured, falls back to a deterministic mock so the app and its
 * tests never require a secret.
 */
export async function rankWithModel(
  candidates: ScoredCandidate[],
  context: RankerRequestContext,
  deps: OpenAIRankerDeps,
): Promise<ModelSelection> {
  if (!deps.apiKey) {
    return mockSelection(candidates);
  }

  const fetchImpl = deps.fetchImpl ?? fetch;
  const evidenceList = candidates
    .map(
      (c, i) =>
        // Evidence is truncated here (not just at candidate-fetch time) to
        // keep the prompt's input-token count down — a real, measured
        // contributor to latency on top of `reasoning.effort`, since the
        // model has to read every candidate's evidence before it can choose
        // one. 500 chars is enough for the model to select and write a
        // two-sentence hook from; it doesn't need the full extract.
        `${i + 1}. id="${c.id}" name="${c.name}" category=${c.category} distanceMeters=${c.distanceMeters} isLegend=${c.isLegend}\nevidence: ${c.evidence.slice(0, 500)}`,
    )
    .join("\n\n");

  const userPrompt = `Locale: ${context.locale}\nSelected interests: ${context.interests.join(", ")}\nDesired reading time: ${context.desiredReadingSeconds}s\n\nCandidates:\n${evidenceList}\n\nChoose at most one candidate id, or null.`;

  const buildBody = (repair: boolean, includeReasoningEffort: boolean) => ({
    model: deps.model,
    // This is a selection + rewrite task grounded entirely in supplied
    // evidence, not a hard reasoning problem — dropping effort to "low" cut
    // a measured ~6x latency reduction (37s -> 6s in testing against the
    // live API) with no observed quality loss. "minimal" trims this further
    // still, since even light deliberation is unneeded here — the model is
    // picking from an already-scored shortlist and rewriting supplied
    // evidence, not reasoning from scratch. Matters directly for the
    // product's "calm searching state" promise. Only sent when known
    // supported (see `supportsReasoningEffort`): some models reject this
    // parameter outright rather than ignoring it.
    ...(includeReasoningEffort ? { reasoning: { effort: "minimal" } } : {}),
    input: [
      { role: "system", content: SYSTEM_PROMPT },
      {
        role: "user",
        content: repair
          ? `${userPrompt}\n\nYour previous output did not conform to the schema. Return ONLY valid JSON matching the schema.`
          : userPrompt,
      },
    ],
    // Reasoning models (e.g. gpt-5-mini) spend a variable chunk of this
    // budget on hidden reasoning tokens before emitting the actual JSON.
    // At "minimal" effort that chunk is small, so 1200 comfortably covers
    // the JSON output fields (well under their combined max lengths) plus
    // reasoning headroom, while keeping real-world cost trivial for a
    // "mini" model.
    max_output_tokens: 1200,
    text: {
      format: {
        type: "json_schema",
        name: "notice_selection",
        schema: RESPONSE_SCHEMA,
        strict: true,
      },
    },
  });

  const callApi = async (repair: boolean): Promise<Response> => {
    const first = await fetchImpl("https://api.openai.com/v1/responses", {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        Authorization: `Bearer ${deps.apiKey}`,
      },
      body: JSON.stringify(buildBody(repair, supportsReasoningEffort)),
    });

    if (first.status === 400 && supportsReasoningEffort) {
      const cloned = (await first
        .clone()
        .json()
        .catch(() => null)) as { error?: { param?: string } } | null;
      if (cloned?.error?.param === "reasoning.effort") {
        supportsReasoningEffort = false;
        return fetchImpl("https://api.openai.com/v1/responses", {
          method: "POST",
          headers: {
            "Content-Type": "application/json",
            Authorization: `Bearer ${deps.apiKey}`,
          },
          body: JSON.stringify(buildBody(repair, false)),
        });
      }
    }
    return first;
  };

  const attempt = async (repair: boolean): Promise<ModelSelection> => {
    const response = await callApi(repair);

    if (!response.ok) {
      throw new Error(`OpenAI request failed: ${response.status}`);
    }

    const json = (await response.json()) as {
      output_text?: string;
      output?: Array<{
        content?: Array<{ type: string; text?: string }>;
      }>;
    };

    const raw =
      json.output_text ??
      json.output
        ?.flatMap((item) => item.content ?? [])
        .find((c) => c.type === "output_text")?.text;

    if (!raw) throw new Error("OpenAI response missing structured output");

    const parsed = JSON.parse(raw);
    return ModelSelectionSchema.parse(parsed);
  };

  try {
    return await attempt(false);
  } catch {
    return await attempt(true);
  }
}

function mockSelection(candidates: ScoredCandidate[]): ModelSelection {
  const best = candidates[0];
  if (!best) return { selectedCandidateId: null };
  return {
    selectedCandidateId: best.id,
    category: best.category,
    truthLabel: best.isLegend ? "legend" : "verified",
    lookInstruction: `Look toward ${best.name}`,
    title: best.name,
    story: firstSentences(best.evidence, 2),
    whyItMatters: firstSentences(best.evidence, 1) || "It shaped this corner of the city.",
    more: best.evidence.slice(0, 600),
    confidence: best.distanceMeters < 150 ? "high" : "medium",
  };
}

function firstSentences(text: string, count: number): string {
  const sentences = text.match(/[^.!?]+[.!?]+/g) ?? [text];
  return sentences.slice(0, count).join(" ").trim();
}
