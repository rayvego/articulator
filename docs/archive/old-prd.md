```json
Wordsmith — Product Design Document
```

## What it is

A passive Mac app that watches you write across every app, detects vague or weak words, and suggests precise replacements inline — without interrupting your flow. It is not a grammar checker. It is not a massive rewriter. It targets one specific failure mode: words the brain reaches for when it stops trying to find the right one.

---

## The problem it solves

Most people own a larger vocabulary than they actively use. The retrieval mechanism atrophies. The brain learns that "very tired", "things", and "insane" are acceptable exits, so it stops searching for "exhausted", "constraints", and "staggering." The more you accept the exit, the harder retrieval gets. Writing degrades not because you lack the words but because you stopped reaching for them.

Existing tools don't fix this. Grammarly catches grammar. Hemingway catches passive voice. Nothing catches the specific pattern of vague-word dependency passively, across all apps, with an interaction model designed to rebuild retrieval rather than just replace output.

---

## What it is not

- Not a massive rewriter. It keeps your tone and rawness, just better wording and better, more direct framing
- Not a distraction. It never interrupts mid-sentence or demands your attention.
- Not a crutch by default. The interaction is designed so that passive acceptance is slightly harder than active engagement.

---

## The target patterns

These are the only things it catches. Scope is intentionally narrow.

**Vague intensifiers**
`very [adjective]` → single precise adjective
`really [adjective]` → same
`super [adjective]` → same
`extremely [adjective]` → same

Examples: very bad → awful / terrible / grim (context-dependent), very tired → exhausted, very happy → elated, very cold describing a person → distant or icy

**Placeholder nouns**
`things` → the specific noun the sentence implies
`stuff` → same
`something` → same when the referent is clear from context

Examples: "I need to fix these things" in a bug context → "I need to fix these bugs", "there's something off about it" → "there's an inconsistency" or "there's a gap"

**Vague intensifiers used as adjectives**
`insane` when meaning extreme or remarkable
`crazy` when meaning unexpected or severe
`wild` when meaning surprising or dramatic
`massive` when a more specific scale word exists

**Hedges that weaken the sentence**
`kind of` / `sort of` — usually just deleted, occasionally replaced
`a bit` when the sentence would be stronger without qualification

**Generic catch-all**
`a lot of` → numerous / frequent / abundant / relentless depending on context

---

## How it works — full interaction flow

### Trigger
After every completed sentence (`.`, `?`, `!`) or every 10 words if no punctuation, it fires a call in the background. You keep writing. The call is async and trails behind your cursor. Or a custom key that triggers it on the last sentence or last few words or lets you select.

### Step 1 — Highlight (1.5 seconds)
The target word/phrase/sentence gets a subtle underline or glow. No suggestion visible yet. This is deliberate. This window is where you try to find the word yourself. The app gives you the cue that something is weak before it gives you the answer.

### Step 2 — Suggestion appears
Strikethrough animates across the original word. The replacement fades up simultaneously on top. The animation is smooth and fast — 120ms, spring physics, native macOS quality.

### Step 3 — You decide
- **Tab** — accept, replacement is written into the text field, overlay disappears
- **Esc** — dismisses the suggestion, nothing changes
- **Ignore for 3 seconds** — auto-dismisses silently

One suggestion visible at a time. If multiple suggestions are queued from back-to-back sentences, they appear sequentially after each accept or dismiss — never simultaneously.

---

## The learning mechanic

The 1.5-second highlight delay before showing the answer is the most important design decision in the app.

It turns every suggestion into a low-friction retrieval attempt. Your brain just produced the weak word. The highlight tells you it was weak. The gap forces you to search for the better one before the answer appears. This is spaced retrieval at the exact moment of failure — the condition under which vocabulary acquisition is most durable.

If you find the word during the gap and it matches the suggestion, you experience confirmation. If you don't find it, the suggestion lands harder than it would have otherwise because your brain just tried and failed.

Over weeks, the measurable outcome is: frequency of finding the word during the gap increases. That is the signal that the app is working — not the number of replacements accepted, but the number of times you beat the suggestion to it.

---

## UX quality bar

The interaction has to feel like a native macOS feature, not a third-party tool. If it looks like a tooltip or a browser extension overlay, it fails. The bar is: someone watching you type should think this is a macOS Sequoia feature, not an installed app.

Specific quality requirements:
- Animation runs at 120fps on ProMotion displays
- Overlay is pixel-perfectly anchored to the word, not floating near it
- Overlay repositions smoothly as text reflows while you keep typing
- Strikethrough draws left-to-right in ~100ms, not a static line appearing
- No flicker, no lag, no misalignment
- Stale suggestions (word was edited before response arrived) are silently discarded — never show a suggestion for text that no longer exists

---

## Context sent to the model

Every API call sends:
- The full text content of the current field — not just the last sentence
- The most recent sentence explicitly flagged as the target

Full context is required because the right replacement word depends on surrounding meaning. "Very cold" in a weather description → frigid. "Very cold" describing a person's response → distant. Without context the model guesses wrong.

---

## What the model returns

A single JSON object, nothing else:

```json
{"original": "very tired", "replacement": "exhausted"}
```

Or `null` if nothing in the sentence is worth changing.

Output is capped at ~15 tokens. This keeps latency low regardless of input length, since generation time — not context reading — is what determines response speed.

Maybe we should have a few modes where one API is running for a few words, one is running for the entire sentence, and it's possible to not give a suggestion if the model thinks it's already good.

---

## Response speed requirement

The suggestion must appear within 1–2 seconds of the sentence ending. Longer than that and the suggestion interrupts rather than trails. The async model only works if the trail is short enough to feel connected to what you just wrote.

This requires:
- A fast model (Groq-hosted or equivalent)
- Tight output format (15 tokens max) but not sure if I want to limit the output tokens.
- Calls fired slightly early — on clause breaks, not just full stops — so the response arrives right as the sentence finishes
- System prompt cached server-side so repeated calls don't re-process static instructions

---

## Prompt constraints

The system prompt must explicitly prevent AI writing style from bleeding in. The replacement should always be a word the user plausibly would have written — just a more precise version of what they reached for. No elevated register. No formal substitutions for casual text. No word that would make the sentence sound like it was written by a different person.

The user should be able to include a short personal note in settings — e.g. "I write casually, not formally" or "I'm writing technical documentation" — that gets appended to the system prompt on every call.

---