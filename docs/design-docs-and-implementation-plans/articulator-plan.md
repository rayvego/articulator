# Articulator implementation plan

**Next step.** Use v1.2 for everyday writing. Keep the installed copy in `~/Applications/Articulator.app` separate from development builds.

**Current state.** The native editor stores notes and Trash in `~/Library/Application Support/Articulator/Notes.sqlite` and restores the last selected note. ⌘J and ⌘L support an optional word list. ⌘I supports a separate phrase list. The craft demo and shortcut are removed.

At every session start and after compaction, read [product decisions](articulator.md) and this plan. Check the current checkout before resuming. Update the next step and current state at each stopping point. Record new product decisions in the companion doc. Commit both with the work they describe.

Check a box only after recording how you verified it. For skipped work, record the reason and the condition for resuming. Keep unresolved results open.

## Preparation

- [x] Check the earlier clarity work. Read the prompt rules and the existing trial runner. Confirmed that the runner asks for a full draft, so it needs adaptation for a selection.
- [x] Identify the Rayvel inputs. Inspected the lexicon, both pattern indexes, a canonical pattern, and the taste guide. The canonical pattern includes `requires`, which its index row omits.
- [x] Record the command priorities. Checked the product doc against the latest request. Words require explicit lexicon candidates, clarity can take a normal AI delay, and craft is for the second pass.

## Development workflow

Build 23: `--verify --timestamps-only` migrated a synthetic pre-timestamp database, checked active and trashed notes, and verified creation, content changes, unchanged saves, folder moves, last-note replacement, restoration and reopening. Existing creation dates remain unknown.

Build 22: `--verify --capture --lookup-only` checked editor width, visible rectangle and caret coordinates across repeated word and phrase lookups and dismissal near the end of a long wrapped note. Inspected the overlay in normal and Focus Mode. `testFindPhrase` and `testWritingAndPanels` passed keyboard navigation, meaning, related choices, mouse selection, undo and the toolbar helper. VoiceOver and live network timing remain untested.

Build 21: `testWordCount` passed pointer hover, italics, dividers, keyboard selection and Focus Mode. `--verify --capture --count-only` checked hover exit, the menu toggle and keyboard focus. Inspected complete windows in both appearances and Focus Mode. The count runs locally off the main thread while hovering. VoiceOver remains untested.

Build 20: `testReuseBlankNote` passed repeated ⌘N on a blank draft, reopening a whitespace-only draft from another note, and creating a fresh draft when a real note has the title “New Note”. Existing duplicate drafts remain untouched.

Build 19: switched to a lighter Gaussian blur. The focused privacy check passed. Inspected dark and white captures, including rapid reversal and the clear editor after reactivation.

Build 18: `--verify --capture --privacy-only` switched to Finder and back with an isolated draft. Checked title privacy during autosave, selection, scroll position and editor focus. Inspected the inactive dark window, reversal, and White Mode in Focus Mode with injected Reduce Motion. System Reduce Motion, modal dialogs, Mission Control and VoiceOver remain untested.

Build 17: `--verify --click-only` reproduced the cross-line click replay with the window active. The fixed build checked the animation endpoints and intermediate presentation position during a synthetic held click, then confirmed no replay on release. Physical mouse and trackpad testing and system Reduce Motion remain open.

Version 1.2 (build 16) includes White Mode, inline italics, full-width dividers and the caret fixes from builds 11–15.

Use focused checks by default. Reserve full test runs for changes that need broad coverage.

Build 15: restored vertical and diagonal glides and checked their animations. `--verify --capture --divider-only` captured one continuous selection rectangle on the last divider in both appearances, a middle divider and the return to normal text selection. Checked the pixels across the former seam. `testDivider` passed clicking, arrow navigation, Backspace, undo and relaunch. System Reduce Motion and VoiceOver remain untested.

Build 14: reproduced the caret advancing past a newline after each hyphen. Applying italic attributes after character processing fixed it. AppKit also substituted an em dash after the caret moved. Filtering checking results was unreliable, so disable smart dashes in the editor. Three consecutive native divider tests passed, including pausing after two hyphens, selection by Left, Up and Backspace, deletion and relaunch. Inspected full-width selection and the focused window. System Reduce Motion, VoiceOver and IME composition remain untested.

Build 13: `make -C app capture` checked two full-width dividers and inline hyphens. Inspected the complete white window with panels open and dark window with both closed. The native divider test passed typing, deletion and relaunch on retry. The first run saw an unexpected trailing character after relaunch. The italic test passed. System Reduce Motion and VoiceOver remain untested.

Build 12: `make -C app capture` and `verify` checked italic rendering, titles, undo and multi-paragraph edits. Inspected Manrope in dark and white windows with panels closed and open. `testItalic` and `testTypingUndoAndLineDelete` passed, including ⌘⇧I, undo, redo and reopening after ⌘Q. The initial forced test termination missed the pending save. Hidden underscores remain character positions and can appear in copied text. VoiceOver, IME composition and system Reduce Motion remain untested.

Build 11: `make -C app capture` checked the White Mode menu state, saved preference, rapid toggles, selection and focus. Inspected both appearances with panels open and closed. `testWhiteModePreservesUndoAndDraft` exercised menu clicks, undo, redo, relaunch and typing. The test runner could not read the app’s preference suite directly. Keyboard-only menu navigation was inconclusive. VoiceOver and system Reduce Motion remain untested.

Version 1.1 (build 10) marks the release of builds 5–9: native hide commands, bundled fonts, undo and line deletion fixes, Delete All in Trash, loading shimmer and smooth caret movement.

Build 9: `make -C app capture` recorded the highlight at two positions and checked dismissal, caret movement, rapid reversal, settling and typing. Seven UI tests passed on the first complete run. Two failed to attach screenshots and passed on retry after making attachments conditional on screen capture access. The motion checks used synthetic input. System Reduce Motion, dictation and mouse tracking remain untested.

Build 8 adds Delete All… inside Trash. Both Trash UI tests passed on isolated libraries. Cancel preserved both notes. Confirming removed both and kept the active draft through relaunch. Inspected the expanded and collapsed states, and ran `make -C app capture`. VoiceOver and keyboard-only confirmation remain untested.

Build 7 reserves ⌘Backspace for editing. The native test reproduced single-step undo of continuous typing and accidental note deletion. All eight UI tests passed after the change, including undo and redo across a pause, line deletion and its undo, and moving a note to Trash via File. `make -C app capture` passed. The one-second threshold is a local choice; Apple Notes timing was not measured.

Build 5 restores standard macOS hide commands. `make -C app verify` reproduced the missing Hide Others command, then checked the native action and target and routed ⌥⌘H to a test receiver. The test leaves other applications visible.

Build 4 ships the MIT license and GRDB notice without vocabulary files. The local reader matched all 913 words and 840 phrase headings from build 2. `make -C app capture` verified outgoing prompts before adding files, after editing them and after removal. Inspected the full helper and focused windows. No live private requests were sent.

Build 2 adds the white and coral icon from `Articulator-icons/Porcelain.svg`. `make -C app verify` passed. Verified the installed signature and inspected the running app’s icon through `NSRunningApplication`.

Release builds on this Mac use the “Articulator Local Development” identity in the login Keychain. Its user trust is limited to code signing. `app/Release.xcconfig` includes the ignored `app/LocalSigning.xcconfig` with `CODE_SIGN_STYLE = Manual` and `CODE_SIGN_IDENTITY` pinned to the certificate fingerprint. Keep that file across clean builds. Other Macs default to ad hoc signing. The certificate expires December 26, 2031.

Verified that changing `CURRENT_PROJECT_VERSION` changed the code hash while preserving the designated requirement, and that `codesign --verify --strict` accepted the second build against the first requirement. Restored the normal release and ran `make -C app verify`. The existing Gemini item may require one “Always Allow” approval for this identity. No personal Keychain item was read during verification.

- [x] Check the installed toolchain before starting. Swift compiled and ran a TextKit 2 selection edit. `xcodebuild -version` reported Command Line Tools only. `xcrun --find xctrace` failed.
- [x] Verify full Xcode. `make -C app toolchain` confirmed Xcode 27.3, completed first launch, Instruments templates, and XcodeGen. The Makefile selects `/Applications/Xcode.app` for this project.
- [x] Generate a macOS project, shared app scheme, and UI test target from `project.yml`. `make -C app ui` built and launched the app. `testWritingAndPanels` passed typing, ⌘J, Down, Return, ⌘Z, and clicking the helper toolbar button to open and close the panel.
- [x] Check the complete window with `make -C app capture`. Inspected the sidebar, both panes, and the focused writing layout. The native toolbar shares the traffic-light row. The in-process check passed rapid inspector reversal and the injected Reduce Motion path. Test physical clicks and the system setting separately.
- [x] Run `make -C app verify` from the repository root. Xcode builds a release app with GRDB. The checks use a disposable library. `make -C app capture` writes complete window images under `app/.build/`. `make -C app run` opens the release app with the real library.
- [ ] Extend XCUITest to cover selection commands, resizing, and reopening with isolated storage. Include cancellation and offline cases as those features land.
- [ ] Establish a release baseline before optimizing. Use signposts, Instruments Time Profiler, animation hitches, and Allocations. Measure launch to editable note, input to displayed text, scrolling, memory, and shortcut to visible result. Record hardware, build, fixture, power state, cache state, repetitions, median, and tail latency. Compare identical workloads and confirm the intended work finished.

For each change, run the affected checks and inspect the result. Review the diff before committing. Record evidence and blocked checks here. Repeat the complete workflow at integration.

## Track A. Native editor

### A1. Try the writing experience

The in-process check used AppKit menu equivalents, synthetic arrow, Return, and Escape events, and the text view's undo manager. It verified insertion, replacement, undo, craft dismissal without changes, focus and selection on resize, sidebar toggles, stale choice dismissal, and changing to Georgia. The initial verifier crashed on an undo assertion and an invalid grouping attempt. It now reports failed checks with a nonzero exit and groups synthetic edits separately. This does not verify system keyboard routing or real event grouping.

Build 6 bundles the upright variable fonts Inter and Manrope from Google Fonts with their SIL Open Font License 1.1 files. AppKit registers the `Fonts` resource folder through `ATSApplicationFontsPath`. On a Mac without either font installed, `make -C app capture` selected both in the toolbar and checked the family, menu checkmark, saved preference and unchanged text. Inspected both fonts and the full window with panels shown and hidden. VoiceOver and system Reduce Motion remain untested.

- [ ] Create the Swift macOS app in `app/`. Embed an AppKit text view in SwiftUI. Apply the agreed colors and try the font choices. Check font availability and redistribution rights.
- [ ] Show a note with both sidebars. Try each sidebar collapsed and both hidden. Confirm that resizing and helper updates preserve focus, cursor position, selection, and scroll position.
- [ ] Try all three commands with fixed results. Verify that typing, pausing, and selecting alone do nothing. Test adjective and adverb requests, dismissal, insertion, replacement, and undo. Confirm shortcut choices and selection behavior.

### A2. Save and reopen notes

- [x] Add recoverable deletion. All seven native UI tests passed, including ⌘Delete, relaunch, Restore, right-click deletion, canceling and confirming permanent deletion, and deleting a folder while keeping its note. Release verification on disposable databases covered deleting the last note, restoring after folder removal, and reopening after permanent deletion. Inspected the full window with Trash collapsed and in Focus Mode. VoiceOver and system Reduce Motion remain untested.

The sidebar tracks drags inside its scroll view and highlights the destination folder. The existing move action flushes edits and updates SQLite. Keep the context menu for destinations outside the visible area. `make -C app capture` checked ⌘. with a selected phrase, restoration of the helper and insertion after restoring. Inspected the complete window and 32-point margins with panels shown and hidden. Dragging with a trackpad, very large folders, and VoiceOver remain untested.

- [x] Store notes and folders locally with GRDB. XCUITest created a folder, moved a note through its context menu, and checked the new location after relaunch. Another test switched notes, typed immediately after a sidebar click, quit, and confirmed both notes after relaunch.
- [x] Save after a 300 ms typing pause. `make -C app verify` checked the persisted body, isolated undo history, a SQLite trigger that rejected a write, the visible warning, retry, and reopening through a second connection.
- [ ] Check launch, typing, and scrolling with a long note on the target Mac. Use Instruments to look for main-thread work during saves and helper updates. Repeat with inference active after integration.

### First release baseline

`make -C app benchmark` on the M4 Pro on battery used a seeded 4,000-line note and seven fresh process launches with warm file caches. Each run checked editor focus, 40 insertions, 40 scroll steps, and the restored fixture. All passed. The benchmark writes local samples to `app/.build/baseline.json`.

| Measurement | Median | 95th percentile | Range |
| --- | ---: | ---: | ---: |
| Process start to editable window and drawing submission | 253.98 ms | 274.05 ms | 251.46 to 274.05 ms |
| Synthetic insertion through drawing submission | 1.81 ms | 2.05 ms | 1.55 to 6.88 ms |
| Programmatic scroll through drawing submission | 1.73 ms | 1.95 ms | 1.38 to 3.20 ms |
| Peak resident memory through the scroll sequence | 111.23 MiB | 111.41 MiB | 111.16 to 111.41 MiB |

Drawing submission stops at `CATransaction.flush()`. Hardware input, display presentation, cold caches, and dropped frames remain unmeasured. The launch and memory percentiles are maxima for this small sample. A separate Time Profiler trace of `--verify` showed editor setup on the main thread. It did not establish the cause of tail latency. Collect an Animation Hitches trace before making claims about smoothness.

## Track B. Intelligence experiments

### B1. Establish the comparison

- [ ] Build a repeatable Python runner in `experiments/`. Keep it independent of the app. Use fixed examples for development and reserve unseen examples for the final comparison.
- [ ] Record the input, candidate sources, prompt version, library revision, model, runtime, quantization, cache state, and output for each trial. Keep private writing and credentials out of Git. Confirm permission before sending private material to a hosted model.
- [ ] Compare outputs blind. Agree on the minimum useful quality per command before choosing a winner. Keep failures and timeouts in the results. Repeat identical cases in varied order on the 48 GB M4 Pro. Separate cold starts, warm runs, and reused prompt prefixes.
- [ ] Compare local options such as MLX and llama.cpp with approved hosted options. Record memory use and latency distributions, including median and 95th percentile, with sample counts. Verify cache reuse before attributing a gain to caching.

### B2. Find words first

#### Second pilot, December 27

The synthetic pilot used 16 prompts and 12 fresh prompts. The fresh prompts were unseen when the initial instructions were written. Each example has one reference word. A match is a retrieval check. Other completions can be equally useful. The ranking criteria for the writer are meaning, grammatical fit, voice, and whether any choice helps them continue.

Apple English sentence embeddings ranked local senses, words, and examples by maximum cosine similarity. The top 32 contained only one of nine target words on the initial set. The local grammatical filter retained seven of nine. It also dropped valid words such as "feign". Keep both as experimental controls. No vector database is needed for this test.

The original Gemini 3.5 Flash-Lite prompt returned five distinct words on all 28 examples with and without the 913 single-word entries. With the list, it returned 15 of 16 Rayvel targets in the top five, versus eight unaided. Both returned 10 of 12 general targets. The overall first choice matched the reference on 12 of 28 prompts with the list and 13 without. Inspect individual outputs for invented words and grammatical errors.

| Flash-Lite input | First complete word, median | 95th percentile | Range | Five words, median |
| --- | ---: | ---: | ---: | ---: |
| Full single-word list | 605 ms | 1,082 ms | 438 to 1,799 ms | 630 ms |
| No list | 558 ms | 1,026 ms | 419 to 1,107 ms | 583 ms |

Each row uses one streaming request per prompt across two batches. The timer starts before HTTP submission and stops at a complete alphabetic line or a final stop. It excludes app rendering. Connection and provider cache states varied. Only two full-list requests beat 500 ms. The spread exceeds the median difference. Repeat matched runs before claiming a speed difference.

On the first 16 full-list prompts, the model returned as Gemini 3.6 Flash found all nine Rayvel targets but missed several everyday ones. Apple's on-device model returned one of nine. The fresh stricter prompt produced incomplete lists on all 12 Gemini 2.5 Flash-Lite calls. Gemini 3.1 Flash-Lite completed those cases. No provider is selected.

Three style instructions alone produced misses such as "balmy" for a freezing night. An offline alternative combines existing lists. It reserves the unaided first word and tries up to one or three additional Rayvel words. Identical lists share credit. This is a preference test, with no measured runtime for a two-request product. The review has no external dependencies. Save choices on the final screen.

To reproduce from the repository root, use Xcode, Python with `requests`, and an environment-only `GEMINI_API_KEY` for cloud calls. The cloud runner sends synthetic prompts and single-word entries. Keep the local glosses and source examples off the network. Use new run names for new trials. Source library revision was `6329286`.

```sh
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
cd experiments/words
xcrun swift prepare.swift
xcrun swift local.swift apple-pilot
python3 cloud.py google-pilot
python3 cloud.py fresh-original --fresh --models gemini-3.5-flash-lite --modes control all
python3 cloud.py fresh-precision --fresh --models gemini-3.5-flash-lite gemini-3.1-flash-lite gemini-2.5-flash-lite --modes all --styles precision
python3 cloud.py style-pilot --models gemini-3.5-flash-lite --modes all --styles natural precise adventurous
python3 cloud.py pos-pilot --models gemini-3.5-flash-lite --modes pos
python3 report.py google-pilot fresh-original --blend
python3 -m unittest
```

#### First pilot

Run `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcrun swift experiments/words/trial.swift` on a Mac with Apple Intelligence. The pilot uses synthetic contexts and the local Foundation Models framework. Each run saves prompts and raw replies in an ignored results folder.

The first trial compared an unaided control with all 926 unique word entries. All three adverb cases with the full list started with "blithely" and "glibly", even for an embarrassed smile. Reversing the list changed the answers and sometimes produced the wrong part of speech. The everyday case lost "delete" when the catalog was included. This is evidence against shipping this prompt. It is too small to choose a model or estimate quality.

- [x] Ran incomplete sentences, uncommon entries, everyday wording, adjectives, and adverbs. Checked matching endings for **glibly** and **blithely**, **relief** and **unease**, and **hot** and **cold**. Add explicit competing senses of the same word before promotion.
- [ ] Run an unaided model as a control only. Compare supplying the whole word list, supplying short senses, and retrieving a shortlist. Test merging a separate Rayvel shortlist with general suggestions before ranking.
- [ ] For each missed target, inspect whether the candidate reached the ranker and where it placed. Separate retrieval misses from ranking errors. Verify that a useful uncommon word can surface when the control omits it. Check that irrelevant rare words stay out.
- [ ] Judge whether the writer would use any of the first five choices. Time the first usable choice and the first five from invocation, including retrieval. Record incomplete lists separately. Choose the fastest approach that meets the quality bar.

### B3. Rewrite for clarity

The uncertainty check blocked a polite request containing “if you could let us know”. Removed local wording, number and keyboard-pattern checks from ⌘L at the writer’s request. `make -C app verify` covers rephrased uncertainty, polite requests and numbers written as words.

- [x] Adapted the earlier clarity rules for selected text. `make -C app clarity-smoke` uses an environment-only `GEMINI_API_KEY` and eight synthetic inputs, comparing Flash and Flash-Lite with Rayvel against Flash alone. Personal writing was excluded.

Flash with Rayvel preserved “I think it might help” while cutting filler and produced “a perfunctory review”, “tenuous” and “sheepishly”. The control also found these words. This pilot does not establish a quality gain from the bank. Flash-Lite sometimes turned uncertainty into advice. Use Flash provisionally. The conditional shipping example lost part of the explanation in one run. The final prompt explicitly preserves uncertainty markers and risk statements. It left that example and a vague request unchanged. The eight Flash calls with Rayvel took 1.02–1.36 seconds each from provider invocation through parsing, with one sample per passage, unknown cache state and no UI rendering. Repeat before drawing latency conclusions.

`make -C app capture` verified whitespace, partial selection replacement, undo, cursor cancellation and rejection of empty replacements. The full window was inspected with the preview open and both panels closed. `make -C app ui` exercised preview, Return, undo, unchanged text and offline errors with an isolated provider. Live network tests used the Swift provider separately.
- [ ] Compare complete rewrites for clarity, fidelity, and voice. Reject changes that invent facts or strengthen claims. Record time to a readable rewrite. Allow normal inference latency.

### B4. Find craft patterns

Deferred beyond v1. The taste guide directly references 33 of 190 pattern IDs. Preserve the distinction between taste evidence and the full pattern library. The preliminary local trial did not establish a reliable ranking method. Skip Apple Foundation Models in future comparisons. No hosted craft comparison has run and no architecture is settled.

- [ ] Build cases with subtle structural matches, multiple plausible techniques, serious and playful contexts, and no useful match. Include atomic and compound patterns.
- [ ] Compare a complete compact catalog plus current taste with richer source context, semantic shortlists, and a model that identifies opportunities before retrieval. Check whether shortlists discard useful patterns. Test cached prompts separately.
- [ ] Validate returned IDs against Rayvel. Load examples from canonical files. Judge the explanation, fit, missed opportunities, and ability to abstain. Reject outputs that rewrite the selection. Prefer usefulness over speed here.
- [ ] Record each command's chosen model, context strategy, evidence, and remaining limitations in the product doc. Leave a decision open if no option passes.

## Integration and release checks

- [ ] Connect each command once its experiment passes. Start with words, then clarity, then craft. Verify streaming in the app and repeat timing from shortcut to visible result.
- [ ] Test late responses after typing, moving the cursor, changing the selection, switching notes, dismissing the helper, and invoking another command. Verify that stale text cannot be inserted or replaced.
- [ ] Test unavailable models, missing Rayvel files, and offline writing. Change a library entry and confirm that the next index refresh uses it. Verify the app leaves the source files untouched.
- [ ] Repeat the writing and persistence checks with real inference. Verify that no assistance runs before a shortcut and that craft never edits the note.
- [ ] Review the finished behavior against the product doc. Move stable implementation facts to `docs/codebase-context/` and list any remaining work here.

## Word integration

`make -C app ui` passed five tests including ⌘I, Tab, related phrases, Back, insertion and undo. `make -C app capture` checked selection replacement and undo, and the complete window was inspected with both panels open and closed. Compared the signed resource with the source: 842 headings, 840 distinct. `make -C app phrase-smoke` tested Gemini using synthetic text and three generic phrases. It returned eight choices, a meaning, two examples and eight distinct follow-ups. The full bank was kept local. First-use consent and live quality with the full bank remain untested.

Expanded meanings use a structured Gemini response. The app checks for a definition and two distinct examples containing the expression before displaying or caching them. Verified with a live synthetic lookup for “bittersweet” and a full-window capture of “futility”.

The writer brought contextual meanings into scope. `make -C app ui` uses an isolated provider. XCUITest exercised Tab, related choices, Back, insertion, selection replacement with a phrase, and undo. `make -C app capture` checked rapid filter changes, dismissal, note switching, a simulated offline error, writing after the error, rapid panel reversal and injected Reduce Motion. Inspected full windows with both panels open and closed. System Reduce Motion, VoiceOver, Keychain persistence across builds, and provider billing errors still need manual verification.

`make -C app word-smoke` uses `GEMINI_API_KEY` for six live requests on synthetic text with the app’s Swift provider. It includes local word headings if present. Local notes are never used by this check.

`make -C app capture` verified that `asdfasdf` followed by a newline and a selected keyboard mash start no lookup. Short and uncommon inputs still pass the local check. The live smoke test confirmed Gemini declined a separate random string. The local patterns are conservative heuristics and model judgments can vary.

Flash-Lite often supplied near synonyms on open-ended passages. It returned “triumphantly desolate” for mixed feelings about someone else's progress. The same five checks with the Gemini 3.5 Flash endpoint returned a wider range from “envious” to “galvanized”, “bittersweet” for the selected description, and five new related expressions. Use Flash provisionally despite the higher latency observed in the earlier pilot. Some choices remain awkward in place. This small sample reflects developer judgment. Check more ambiguous contexts and measure actual app latency before settling the provider.
