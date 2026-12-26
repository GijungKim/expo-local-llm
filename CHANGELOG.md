# Changelog

## Unreleased

- Fix iOS constrained output mixing up fields when nested objects share a name, such as `home.address` and `office.address`.
- Preserve JavaScript field order in iOS output schemas, streamed snapshots and final JSON. Rebuild the native app to pick up both fixes.

## 0.11.0 — 2026-11-28

- Support Expo's iOS Swift Package Manager autolinking preview alongside CocoaPods. The SwiftPM path requires `expo` 58.0.19 or later.

## 0.10.0 — 2026-11-05

- Set Android’s `experimental` capability to `false`; retain the field as an integration maturity indicator. Hardware verification remains documented separately.
- Behavior/type change: Android `generateObject()` calls without a mode now run inference instead of rejecting. `LocalLLMCapabilities` requires `objectGenerationMode`; update manually constructed capability objects and test fixtures. Unsupported-output error wording also changed; branch on error codes rather than messages.

- Make `generateObject()` portable by default: automatic mode uses native schema constraints where available and validated text generation with bounded repair otherwise. Expose the selected path as `getCapabilities().objectGenerationMode`; explicit constrained and validated modes retain their strict behavior.
- Reconcile Android tool-stream callbacks with the SDK’s complete final response so terminal-only text is delivered without duplication. When callbacks diverge, the final response wins: a corrective token event carries an empty `token` and replacement `accumulated`. Direct listeners must read `accumulated` rather than append tokens to reflect corrections; the hook already does.
- Isolate Android readiness/download serialization per model, so a preview download does not block default-model status queries.
- Clear finished download progress and recovered/model-switched readiness errors in the hook while preserving generation failures.
- Add production-session integration coverage and Android runtime image-request tests, including tool follow-up image retention. These checks do not run Gemini Nano inference; Android remains experimental.

## 0.9.0 — 2026-11-05

- Implement Android native function calling through the existing tool API and hook handler servicing. Validate complete batches before sequential dispatch; bound rounds, calls, timeouts, and result bytes. Replay native call/response protocol, retain whole exchange groups, and cancel pending handlers safely across reset, release, and registration changes.
- Add explicit `androidModel: 'default' | 'previewFast'` selection and asynchronous `getModelReadiness()` with per-model availability and tool support. The default remains STABLE + FULL; previewFast selects PREVIEW + FAST. Old Android binaries cannot advertise tool support or silently select default for preview requests. Android remains experimental pending hardware validation.
- Add explicit one-shot `generateObject(..., { mode: 'validated', schema })` on supported Android/iOS text integrations, retaining schema-inferred types. Validate bare JSON against every required field, enum, array item, and nested object; permit at most one additional repair request (`repairAttempts: 0 | 1`, default 1). No coercion, prose extraction, or native-error retry.
- Snapshot task/schema/image records and generation options, use independent sessions per attempt, bound schema/request/response/repair sizes, and support `AbortSignal` cancellation with `AbortError`, session release, and listener cleanup. Tools remain unsupported in one-shot helpers. Validated mode is JS-tested; device verification is pending.
- Keep default/`mode: 'constrained'` behavior and native capability meanings unchanged. Android native runtime-schema JSON remains unsupported because ML Kit requires compiled Kotlin types. No native schema registry, runtime class generation, KSP, hook/streaming changes, or automatic fallback is introduced.

- Accept local image attachments through generation, sessions, and hooks while preserving string prompts. Requests support up to eight images with unique labels and strict local-file validation.
- Add native image understanding on iOS 27+ when built with Xcode 27+ and the ready system model advertises vision support. Completed images remain in the native conversation transcript.
- Upgrade Android to ML Kit Prompt beta5 and Schema alpha2 and coroutines 1.11.0. Image decoding applies EXIF orientation, bounds each image to a 2048-pixel edge, and preserves bitmap ownership across cancellation. Android history retains text and tool protocol only; model image support is reported as unknown and image inference remains experimental.
- Add image capability reporting, stable image error codes, and one- and two-image examples.

**Migration notes:** all Android consumers now require Kotlin 2.3.0+, including text-only apps. Configure the Kotlin Gradle plugin or `expo-build-properties` accordingly and rebuild the native app. Android's minimum SDK remains 26; iOS text generation retains its iOS 26 / Xcode 26.4 minimum.

## 0.8.1

- Fix Android availability in minified release builds, which Expo SDK 58 turns on by default. R8 removed the constructors ML Kit uses to start up, so `getAvailability()` reported `unknown` on every device, including eligible ones. The library now ships a consumer ProGuard rule that keeps them; no app changes are needed beyond rebuilding. A failed availability check is now also logged under the `ExpoLocalLlm` tag instead of being swallowed silently.
- Build and test against Expo SDK 58 (React Native 0.88): the example app and the native compile checks now use SDK 58, with Android compile SDK 37. The library code and the `>=52` peer range are unchanged.
- Document that SDK 58 apps adopt the UIKit scene lifecycle by default, so `ios.enableSceneSupport` is only needed on SDK 57.

## 0.8.0

- Add stable error codes on both platforms. Generation failures (context window exceeded, guardrail violation, refusal, rate limiting, unavailable model, and others) reject with a `LocalLLMErrorCode`, `streamError` events carry `code`, and the hook exposes `errorCode`. Read a caught error's code with `getLocalLLMErrorCode()`.
- Constrain iOS tool-call arguments to each tool's `parameters` with Foundation Models' schema-guided decoding, the same mechanism as structured output. Arguments the model produces now always match the declared types and enums; previously the model wrote free-form JSON inside a string and unparseable arguments reached handlers as `{}`.
- Add `defineTool()`, which types a tool handler's arguments from its `parameters` (string enums become literal unions). `ToolArguments` is now `Record<string, string | number | boolean>` instead of `Record<string, unknown>`, and `ToolParameter.enum` accepts readonly arrays.
- Validate the final JSON of hook `respond` and `streamResponse` calls in JSON mode, as `generateObject()` already did, and expose the result as `completedObject`, typed from the schema. `streamedObject` is now typed from the schema with every field optional.
- Report Android as `experimental` in `getCapabilities()` until generation is validated on Gemini Nano hardware.
- Neutralise `[System]`/`[User]`/`[Assistant]` markers in Android conversation text so a message cannot impersonate instructions or another turn in the flat Gemini Nano prompt.
- Derive the Android library version from `package.json`; it previously reported `0.1.0`.
- Add `tools/model-check`, which runs the library's Foundation Models code (tool calls, schemas, error classification) against the real system model on a Mac, and add it to the release checklist.
- Document that full error-code classification on iOS 27 needs an Xcode 27 build; an Xcode 26.4 build reports the iOS 27 error types as `ERR_GENERATION_FAILED`.

**Migration notes:** errors previously coded `ERR_STREAM` now carry a specific code, and stream error messages no longer start with `Stream error:`. Android model download failures are coded `ERR_MODEL_DOWNLOAD_FAILED`. `registerTool()` now throws when a tool's parameters cannot be turned into a schema, instead of failing later during generation. In JSON mode the hook's `respond` and `streamResponse` reject with `StructuredOutputValidationError` if the final output does not match the schema. Code that cast `streamedObject` from `unknown` can drop the cast. Rebuild the native app; the error codes and constrained tool arguments are native changes.

## 0.7.0

- Add capability discovery and actionable native-module setup diagnostics, separate from model readiness.
- Add `generateObject()` with schema-inferred result types and runtime output validation.
- Accept readonly schema enum tuples for literal inference; consumers editing a `SchemaField` enum should replace the array rather than mutate it in place.
- Reject unsupported Android structured-output requests instead of silently ignoring their configuration.
- Replace the unavailable Android Local Agent dependency with the published ML Kit Prompt API; token limits now follow that SDK rather than a library-imposed 256-token cap.
- Harden generation overlap, cancellation, reset, and download-failure handling.
- Tag native generation events with request identifiers so queued output and tool calls cannot update a newer hook request after reset.
- Add native compilation checks and a physical-device release verification checklist.
- Specify the Apple podspec path explicitly so local file-dependency installs are autolinked reliably.
- Enable UIKit scene support in the example so it launches when built with Xcode 27, and document the app-level requirement.
- Lock example dependencies and restore the lint baseline with an ESLint version supported by the existing import plugin.
- Clarify development-build requirements, Expo Modules integration, and platform-specific guarantees.
- Remove dead optional-coalescing fallbacks and restate `@unchecked Sendable` conformance in the native iOS exceptions.
- Fix an Android crash when a hook configuration change recreated the session: the listener effect could subscribe to the session its cleanup had just released, which Android rejects.

**Migration notes:** missing native code is reported as `moduleUnavailable`, not `notEligible`. Handle the new availability value in exhaustive switches. Explicit JSON mode requires a schema. One-shot helpers reject tools; use `useLocalLLM()` for automatic tool dispatch. Rebuild your native app to pick up native changes. Check capabilities before requesting platform-specific features.

Overlapping requests on the same session now reject instead of replacing an active stream. After cancellation, await the original generation promise before starting another request.

Android support is verified for build, module loading, device eligibility reporting, and unsupported-feature rejection. Text generation and streaming require a Gemini Nano–capable device and have not been validated against that hardware; JVM tests cover the library-side prompt assembly and history trimming instead.

The updated hook requires native request-tagged events. Ship the JavaScript and native changes together in a rebuilt binary; do not deliver this hook update alone to older binaries through EAS Update.

## 0.6.0

Types-only release: tool-call arguments are now honestly typed.

**Breaking (types only):**

- **Tool handler arguments are now `Record<string, unknown>`** (was `Record<string, any>`),
  exported as `ToolArguments` and used by both `ToolDefinition["handler"]` and
  `ToolCallEvent["arguments"]`. The model's arguments were never validated against the
  declared `parameters` — the JSON it produces is passed through as-is — so `any` was
  hiding that. Handlers that read `args.foo` as a string/number now need to narrow or cast;
  template-literal usage (`` `...${args.city}` ``) is unaffected.

## 0.5.0

Cancellation that actually cancels, promise-based stream completion, session reset, one-shot
generation, and working generation options on iOS.

**Breaking:**

- **`streamResponse()` now resolves at stream end with the final text** (was: resolved
  immediately with `void`). `await streamResponse(prompt)` gives you the complete response —
  no more reconstructing "stream finished" from `isGenerating` transitions. On failure the
  promise rejects (in addition to the existing `streamError` event). If the stream is
  cancelled, it resolves with the partial text produced so far and `streamComplete` is
  NOT emitted.
- **`cancelStream()` now actually stops inference.** Previously it only stopped consuming
  tokens — the model kept generating to completion in the background (battery/thermal cost,
  and the busy session could reject the next prompt). The producer task is now cancelled via
  `AsyncThrowingStream.onTermination`.

**New:**

- **`session.reset()`** (also returned from `useLocalLLM`) — clears the conversation
  transcript while keeping instructions, tools, schema, and generation options, and cancels
  any in-flight stream. This replaces the workaround of interpolating a changing key into
  `instructions` to force session recreation. Cheap: model weights are OS-shared; only the
  conversation state is rebuilt.
- **`generate(prompt, config?)`** — one-shot stateless generation: creates a session,
  responds once, releases it. Built for classification/extraction calls where transcript
  accumulation between calls is unwanted.
- **`options.{temperature, maxTokens, topK}` now work on iOS.** These were accepted by the
  type layer but never reached the native model call. They now map to Apple's
  `GenerationOptions` (`temperature`, `maximumResponseTokens`, and `topK` →
  `.random(top:)` sampling). Android behavior unchanged (already applied; `maxTokens`
  still capped at 256 by the SDK).

**Fixed:**

- Tool-call timeout tasks are cancelled as soon as the call resolves, instead of sleeping
  out the full `toolTimeout` in the background after every fast tool handler.

## 0.4.1

Expo SDK 57 support. No runtime or API changes since 0.4.0 — the shipped code is identical;
this release updates the toolchain and documents SDK 57 compatibility.

- **Verified against Expo SDK 57 / React Native 0.86.0:** lint, build, and unit tests at the
  module level; typecheck, `expo-doctor`, and a native iOS build of the example app.
- **Toolchain bumps:** `expo@^57.0.0`, `react-native@0.86.0`, `react@19.2.3` (SDK 57 pins),
  plus an explicit `jest-expo@~57.0.1` devDependency — `expo-module-scripts@56` pins
  `jest-expo@~56`, whose peer deps conflict with RN 0.86 under npm and break the
  `jest-expo/node` preset resolution.
- **Example app** upgraded in lockstep (`expo@^57.0.0`, `expo-build-properties@~57.0.0`).
- **README:** documented supported Expo SDK range (peers allow 52+; tested on 56 and 57).

## 0.4.0

Expo SDK 56 alignment. **Breaking:** iOS deployment target raised from 16.0 to 16.4.

- **iOS deployment target → 16.4** (was 16.0) to match Expo SDK 56's new minimum.
  Consumers on SDK 56 already default to 16.4; consumers on older SDKs must set
  `expo-build-properties` `ios.deploymentTarget: "16.4"` to install.
- **Toolchain bumps:** `expo@^56.0.3`, `expo-module-scripts@^56.0.2`, `react-native@0.85.3`,
  `@types/react@~19.2.14`. Example app upgraded in lockstep
  (`typescript@~6.0.3`, `expo-build-properties@~56.0.13`).
- **Removed `expo-modules-core` from `peerDependencies`** — SDK 56 re-exports it from
  the `expo` package and `expo-doctor` rejects direct installs.
- **TypeScript config:** added explicit `rootDir: "./src"` (required by TS 6.0.3).
- **`prepare` script workaround:** chmod the `expo-module-scripts/bin/expo-module-*` scripts.
  Upstream regression in `expo-module-scripts@56.0.1+` ships them without the executable bit,
  breaking `npm install`. Scoped to the `prepare` lifecycle so it only runs in this repo's
  own dev environment — consumers never see it. No-op once upstream patches.
- **Example app:** removed `newArchEnabled: true` from `app.json` (no longer a valid
  schema property — new architecture is the default).
- **`useLocalLLM` lint cleanup** for stricter React 19 / SDK 56 rules. No public API or
  behavior changes: session creation is now a pure `useMemo`, session-creation errors are
  derived and merged with runtime errors at render time, and initial `availability` is read
  via a lazy `useState` initializer instead of an effect.

## 0.3.1

Docs-only release. No runtime or API changes since 0.3.0.

- **Install guide:** walk through `expo-build-properties` setup so iOS 26 SDK + Apple Intelligence
  requirements are wired correctly out of the box.
- **README:** refreshed the React Native AI library comparison.

## 0.3.0

- **Constrained decoding for structured output (iOS 26+)** — `responseFormat: "json"` with a `schema`
  now uses Apple's `DynamicGenerationSchema` / `GenerationSchema` instead of instruction-based JSON
  guidance. The model is guaranteed to emit a structurally-valid JSON object that matches the schema.
- **Streaming with structured output** — `streamResponse()` now emits `partial` events when a schema
  is set. The hook exposes `streamedJSON` (current partial as JSON string) and `streamedObject`
  (parsed JS value) parallel to `streamedText`.
- **Richer `Schema` type** — schema fields are now a discriminated union supporting `string`
  (with optional `enum`), `number`, `integer`, `boolean`, `array` (with required `items`), and
  `object` (with `properties`). Replaces the prior `Record<string, any>`.
- **`includeSchemaInPrompt` option** (iOS 26+) — pass `false` to omit the schema definition from the
  prompt when you've front-loaded few-shot examples. Defaults to `true`.
- **`validateSchema()` export** — pure TS validator runs inside `createLLMSession` before crossing
  to native. Malformed schemas now throw `SchemaInvalidError` with per-field paths and messages
  instead of opaque native failures. Also exported for callers building schemas at runtime (Zod
  export, form builders, JSON config).

**Breaking (TS only):** the schema type narrowed from `Record<string, any>` to a structural union.
Existing schemas using `{ type: 'string' | 'number' | 'boolean' }` or `{ type: 'array' }` with `items`
keep working; loosely-typed schemas may need updates. No runtime breaking changes.

Validated on iPhone with iOS 26.3 (Apple Intelligence enabled). See `docs/structured-output.png`.

## 0.2.2

- Fix iOS build: `Tool` type from `FoundationModels` was referenced in `LLMSession.swift` which doesn't
  import that framework. Moved to `[DynamicTool]` array (our own type) and let `FoundationModelBridge`
  handle the `[any Tool]` conversion internally.

## 0.2.1

- Fix iOS build error: remove `Events()` from `Class()` block — not supported in ExpoModulesCore
  (SharedObject events are emitted via `session.emit()` and don't need a declaration)

## 0.2.0

- **Tool calling support (iOS 26+)** — register tools with JSON schemas via `useLocalLLM({ tools })`;
  the model invokes them during generation, calls route to JS handlers, results resume the session
- **Structured output** — pass `responseFormat: "json"` with an optional `schema` to get JSON responses
- **`activeToolCalls` state** — hook exposes in-flight tool calls for "using tool..." UI indicators
- **Android tool rejection** — session creation throws immediately if tools are passed on Android,
  surfaced via the hook's `error` state instead of silently falling back to plain generation
- Configurable `toolTimeout` (default 30s) auto-rejects unresponsive JS handlers

**Note:** Tool calling requires iOS 26+ with Apple Intelligence enabled. On-device runtime verification
is recommended before shipping to production. Android tool calling is not yet supported.

## 0.1.3

- Fix streaming text duplication on iOS — `ResponseStream` snapshots are already accumulated, no longer doubled
- Fix `streamComplete` event — sets `streamedText` to final value before clearing `isGenerating`

## 0.1.2

- Fix iOS build — remove `Events()` from `Class()` block (not supported in ExpoModulesCore)
- Fix iOS `SystemLanguageModel.Availability` enum — `.notAvailable` → `.unavailable` to match actual iOS 26 SDK

## 0.1.1

- Fix iOS podspec minimum deployment target (16.0) to allow installation in projects targeting 16.0+

## 0.1.0

Initial release.

- On-device LLM inference via Apple Foundation Models (iOS 26+) and Gemini Nano (Android)
- `useLocalLLM` hook with availability-gated methods
- Streaming text generation with `onToken` events
- Session management via SharedObject/Class DSL
- `downloadModel()` support for Android devices requiring model download
- Availability checking with `ModelAvailability` union type
