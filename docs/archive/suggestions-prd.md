# Articulator: suggestions PRD

Articulator helps me say what I mean in words I'd use. It catches places where I reach for a vague word, skip a detail the reader needs, or bury the point in the way I frame it. This PRD covers what the engine recommends. The [old PRD](old-prd.md) is background for the original word-level rules.

## Suggest an edit, ask, or leave it alone

| Decision | When to use it | What to recommend |
| --- | --- | --- |
| **Suggest an edit** | The draft or its context establishes what I mean, and the wording could communicate it more precisely. | Replace the smallest span that fixes the problem. Reframe or split a sentence when swapping a word would leave the point buried. |
| **Ask** | An important detail is missing, and plausible readings would lead to different edits. | Quote the unclear wording and ask one direct question: "What was it estimating?" If I need to check an earlier message, say so. Use my answer to suggest wording. |
| **Leave it alone** | The intended reader already knows what I mean, or an edit would only change the tone, length, or level of formality. | Give no suggestion. |

Read the surrounding text and use what is known about the recipient. In [#23](../../experiments/clarity/initial-trial/prompt-review.md#23-claude-code--1014-utc), "ran the two things you said" works when the two tasks are clear from the previous exchange. "Other changes" can point to a list the recipient just gave me. In the same prompt, "the other things from dimension's panel" could be "the other settings." "Persist" fits if the feature should retain the selection for later use. The decision depends on what each phrase communicates, even within one prompt.

## What to catch

- **Vague references, actions, and scope.** Check `things`, `stuff`, `something`, `this`, `it`, and `everything` when they leave the reader guessing which thing, who acts, or what is included. "Make sure all versions compile" is clearer than "it should just compile everyting" when all versions is what I mean. Treat "try properly" or "check properly" the same way: name the check if it's known. If it matters and is missing, ask what would count as done.
- **Generic wording.** Keep the old PRD's checks for intensifiers such as `very`, `really`, `super`, and `extremely`, generic adjectives such as `crazy` or `massive`, catch-alls like `a lot of`, and weak hedges such as `kind of`. Suggest a word that captures the right kind or degree. Keep a hedge when I mean to express uncertainty, and keep useful emphasis. "I think" can matter even when the sentence around it needs work.
- **One example followed by an unnamed list.** "Like duct routing and so on" and "tags etc." leave the rest unclear. If there's only one thing in scope, name it. If there are others that matter, name the known ones or ask what else belongs. Preserve "like" when it introduces a useful example and the scope is clear.
- **A point buried behind setup.** Replace "figure out the things first, as in the questions regarding whether…" with the question itself. Make the condition explicit in "this will pause Revit right? then not." Break up chains like "X so Y so Z" if they obscure what to do and why. Start with the request when the setup delays it. Preserve the reasoning that affects the request.
- **A thought that trails off.** Avoid `...` in my draft prose. Use a complete thought when the wording supports one. If a detail is missing, ask for it. Treat "get what I'm saying?" as a cue to check whether the preceding point needs to be stated more clearly. Leave ellipses inside quotes and code alone.

## Match the recipient and keep my voice

For an LLM prompt, state the instruction directly. In the onboarding guide example, "Add instructions for using EMZ to the guide" is clearer than "we also need to tell them about how to use EMZ." Cut "what I want to do is" or "let's" when those words only announce the instruction. A message to a person may need "let's" as an invitation or a softer request as a courtesy. Keep either when it does that work. If the audience is unknown, avoid an edit that depends on assuming I am talking to an LLM.

Keep the facts, uncertainty, intent, and register. Skip grammar, spelling, casing, and tone edits unless they help fix a clarity problem. Use plain English first. [Rayvel's words](../../../2026-rayvel/craft/lexicon/words.md) and [idioms and phrases](../../../2026-rayvel/craft/lexicon/idioms-and-phrases.md) are candidates when they fit the meaning and sound natural. A familiar word can be the most precise one. Leave Rayvel's craft patterns out and keep everyday writing from sounding like a novel.

## Help when I haven't typed the word yet

I can describe what I mean even without a draft. Suggest the closest word or short phrase. Offer a few choices when they differ in a way I might care about, such as mild annoyance versus anger. If the description is too broad to narrow down, ask one question about the distinction. A plain phrase is a good answer when there's no exact single word.

## Use my corrections

When I explain why a suggestion missed or flag wording the engine overlooked, use that feedback on the next attempt. Pay attention to why I chose an alternative and where the choice applies. A term I like in technical prompts is evidence for similar prompts. An explicit preference or a repeated choice is stronger evidence than a single acceptance. The engine should leave a case alone when my feedback says the reference was already clear.

## First review

Use the [trial prompt](../../experiments/clarity/initial-trial/suggestion-prompt.md) with original drafts from [the prompt review](../../experiments/clarity/initial-trial/prompt-review.md). Leave out the annotations until after the first run. Supply earlier messages where they establish a reference. Judge the engine's decision before judging its wording.

| Case | Expected behavior |
| --- | --- |
| #8 and #14, unnamed line and forgotten estimate | Ask what the line is or what was estimated. If I don't remember the estimate, point me back to the earlier message. |
| #4 and #18, implied conditions | Say what to do if Revit pauses and what to check when the ducts are too long. Keep the conditions intact. |
| #23, "the two things" and "other things from dimension's panel" | Leave the first alone with its context. Suggest "settings" for the second. |
| #32 and #40, the request sits behind setup | Suggest the request itself. Keep collaborative wording in a human message when it means joint work. |
| No draft, a word for mild annoyance | Offer a word or short phrase that keeps the intensity low. Rayvel's "peeved" is a candidate if it fits the tone. |

Mark each result **keep**, **missed**, or **unneeded**. For a miss or an unnecessary edit, note what the engine misunderstood and what you'd say instead, if anything. Use a few unannotated drafts as well to see whether the same rules hold on new text.
