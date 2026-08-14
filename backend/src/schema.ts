import { z } from "zod";

export const InterestSchema = z.enum([
  "history",
  "architecture",
  "strange",
  "dark",
]);
export type Interest = z.infer<typeof InterestSchema>;

export const CategorySchema = z.enum([
  "history",
  "architecture",
  "strange",
  "dark",
]);
export type Category = z.infer<typeof CategorySchema>;

export const TruthLabelSchema = z.enum(["verified", "disputed", "legend"]);
export type TruthLabel = z.infer<typeof TruthLabelSchema>;

export const ConfidenceSchema = z.enum(["high", "medium", "low"]);
export type Confidence = z.infer<typeof ConfidenceSchema>;

export const DiscoverRequestSchema = z.object({
  latitude: z.number().min(-90).max(90),
  longitude: z.number().min(-180).max(180),
  headingDegrees: z.number().min(0).max(360).optional(),
  locale: z.string().min(2).max(35).default("en-GB"),
  interests: z.array(InterestSchema).min(1).max(4),
  excludedDiscoveryIds: z.array(z.string().max(200)).max(200).default([]),
  desiredReadingSeconds: z.number().int().min(10).max(90).default(25),
});
export type DiscoverRequest = z.infer<typeof DiscoverRequestSchema>;

export const SourceSchema = z.object({
  title: z.string().min(1),
  url: z.string().url(),
  publisher: z.string().min(1),
});
export type Source = z.infer<typeof SourceSchema>;

export const PlaceSchema = z.object({
  name: z.string().min(1),
  latitude: z.number(),
  longitude: z.number(),
});
export type Place = z.infer<typeof PlaceSchema>;

// A real, sourced thumbnail — never fabricated, never AI-generated, and
// never written by the model (see `discoverService.ts`: attached
// server-side from the candidate exactly like `source`/`place`). Optional:
// most discoveries won't have one, and the client's presentation-style
// resolution treats that as a normal, expected case, not an error.
export const MediaSchema = z.object({
  url: z.string().url(),
  width: z.number().int().min(1),
  height: z.number().int().min(1),
});
export type Media = z.infer<typeof MediaSchema>;

export const DiscoverySchema = z.object({
  id: z.string().min(1),
  category: CategorySchema,
  truthLabel: TruthLabelSchema,
  lookInstruction: z.string().min(1).max(120),
  title: z.string().min(1).max(160),
  story: z.string().min(1).max(400),
  whyItMatters: z.string().min(1).max(300),
  more: z.string().max(900).optional(),
  distanceMeters: z.number().int().min(0),
  bearingDegrees: z.number().min(0).max(360),
  place: PlaceSchema,
  source: SourceSchema,
  confidence: ConfidenceSchema,
  media: MediaSchema.optional(),
});
export type Discovery = z.infer<typeof DiscoverySchema>;

export const FoundResponseSchema = z.object({
  status: z.literal("found"),
  discovery: DiscoverySchema,
});
export type FoundResponse = z.infer<typeof FoundResponseSchema>;

export const AreaFactSchema = z.object({
  text: z.string().min(1),
  sourceTitle: z.string().min(1),
  sourceUrl: z.string().url(),
  sourcePublisher: z.string().min(1),
});
export type AreaFact = z.infer<typeof AreaFactSchema>;

export const NoneResponseSchema = z.object({
  status: z.literal("none"),
  retryAfterMeters: z.number().int().min(0),
  message: z.string().min(1),
  // A lower-key, sourced aside about the surrounding area — never framed as
  // a full "worth interrupting you for" Discovery. Present only when a
  // nearby candidate with real evidence existed but didn't clear the bar
  // (e.g. the model declined it); omitted when there was truly nothing
  // nearby to draw from.
  areaFact: AreaFactSchema.optional(),
});
export type NoneResponse = z.infer<typeof NoneResponseSchema>;

export const DiscoverResponseSchema = z.discriminatedUnion("status", [
  FoundResponseSchema,
  NoneResponseSchema,
]);
export type DiscoverResponse = z.infer<typeof DiscoverResponseSchema>;

export const ErrorResponseSchema = z.object({
  status: z.literal("error"),
  code: z.string(),
  message: z.string(),
});
export type ErrorResponse = z.infer<typeof ErrorResponseSchema>;

/**
 * Shape the model is allowed to produce. It may only choose an existing
 * candidate id (or "none") and write the narrative fields; it never emits
 * coordinates, distances, bearings, source URLs, or ids for anything that
 * wasn't supplied as evidence. Those are re-attached server-side from the
 * matching candidate after validation, so the model cannot fabricate them.
 */
// OpenAI's strict structured-output mode requires the model to always
// include every key, using `null` in place of an omitted optional value
// (see RESPONSE_SCHEMA in openai.ts). `.nullish()` accepts both `null`
// (what the real API sends) and `undefined` (what the deterministic mock
// selection in openai.ts sends, since it never calls the API at all).
export const ModelSelectionSchema = z.object({
  selectedCandidateId: z.string().nullable(),
  category: CategorySchema.nullish(),
  truthLabel: TruthLabelSchema.nullish(),
  lookInstruction: z.string().max(120).nullish(),
  title: z.string().max(160).nullish(),
  story: z.string().max(400).nullish(),
  whyItMatters: z.string().max(300).nullish(),
  more: z.string().max(900).nullish(),
  confidence: ConfidenceSchema.nullish(),
});
export type ModelSelection = z.infer<typeof ModelSelectionSchema>;
