# Articulator implementation plan

**Next step.** Compare shortlists that include the relevant Rayvel senses with the complete word list in B2. Keep the helper marked as fixed examples until real suggestions pass the quality checks. Finish font packaging and verify adjective and adverb controls.

**Current state.** The native editor stores notes in `~/Library/Application Support/Articulator/Notes.sqlite`. It restores the last selected note. The earlier scratch prototype did not store notes. The editor runs independently of the word experiments.

At every session start and after compaction, read [product decisions](articulator.md) and this plan. Check the current checkout before resuming. Update the next step and current state at each stopping point. Record new product decisions in the companion doc. Commit both with the work they describe.

Check a box only after recording how you verified it. For skipped work, record the reason and the condition for resuming. Keep unresolved results open.

## Preparation

- [x] Check the earlier clarity work. Read the prompt rules and the existing trial runner. Confirmed that the runner asks for a full draft, so it needs adaptation for a selection.
- [x] Identify the Rayvel inputs. Inspected the lexicon, both pattern indexes, a canonical pattern, and the taste guide. The canonical pattern includes `requires`, which its index row omits.
- [x] Record the command priorities. Checked the product doc against the latest request. Words require explicit lexicon candidates, clarity can take a normal AI delay, and craft is for the second pass.

## Development workflow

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

The prototype offers installed fonts. This Mac listed Helvetica, Georgia, Kalam, and JetBrains Mono. Inter and Manrope remain disabled when unavailable. No fonts ship in the prototype.

- [ ] Create the Swift macOS app in `app/`. Embed an AppKit text view in SwiftUI. Apply the agreed colors and try the font choices. Check font availability and redistribution rights.
- [ ] Show a note with both sidebars. Try each sidebar collapsed and both hidden. Confirm that resizing and helper updates preserve focus, cursor position, selection, and scroll position.
- [ ] Try all three commands with fixed results. Verify that typing, pausing, and selecting alone do nothing. Test adjective and adverb requests, dismissal, insertion, replacement, and undo. Confirm shortcut choices and selection behavior.

### A2. Save and reopen notes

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

Run `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcrun swift experiments/words/trial.swift` on a Mac with Apple Intelligence. The pilot uses synthetic contexts and the local Foundation Models framework. Each run saves prompts and raw replies in an ignored results folder.

The first trial compared an unaided control with all 926 unique word entries. All three adverb cases with the full list started with "blithely" and "glibly", even for an embarrassed smile. Reversing the list changed the answers and sometimes produced the wrong part of speech. The everyday case lost "delete" when the catalog was included. This is evidence against shipping this prompt. It is too small to choose a model or estimate quality.

- [ ] Include incomplete sentences, uncommon entries, competing senses, everyday wording, and adjective and adverb requests. Pair identical sentence endings with different preceding lines. Include the **glibly** and **blithely** distinction from the product doc.
- [ ] Run an unaided model as a control only. Compare supplying the whole word list, supplying short senses, and retrieving a shortlist. Test merging a separate Rayvel shortlist with general suggestions before ranking.
- [ ] For each missed target, inspect whether the candidate reached the ranker and where it placed. Separate retrieval misses from ranking errors. Verify that a useful uncommon word can surface when the control omits it. Check that irrelevant rare words stay out.
- [ ] Judge whether the writer would use any of the first five choices. Time the first usable choice and the first five from invocation, including retrieval. Record incomplete lists separately. Choose the fastest approach that meets the quality bar.

### B3. Rewrite for clarity

- [ ] Adapt earlier trial examples to selected sentences. Include clear text, uncertainty, ambiguous intent, and facts that a rewrite could distort.
- [ ] Compare complete rewrites for clarity, fidelity, and voice. Reject changes that invent facts or strengthen claims. Record time to a readable rewrite. Allow normal inference latency.

### B4. Find craft patterns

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

## Deferred

* **Contextual meanings.** Skipped for v1 at the writer's request. Revisit after word suggestions work reliably. Test that expanding a word shows only the sense used in the sentence.
