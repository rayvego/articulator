# Articulator implementation plan

**Next step.** Complete the Xcode installation in the Mac App Store and finish first launch. Run `make -C app toolchain` and `make -C app ui`. Finish A1 by checking real shortcuts, the font menu, and scrolling on a long note. Then implement local saves in A2.

**Current state.** A native scratch editor runs with fixed examples. It has no persistence or inference. The earlier clarity trials predate this design. No retrieval or model comparison has run for v1.

At every session start and after compaction, read [product decisions](articulator.md) and this plan. Check the current checkout before resuming. Update the next step and current state at each stopping point. Record new product decisions in the companion doc. Commit both with the work they describe.

Check a box only after recording how you verified it. For skipped work, record the reason and the condition for resuming. Keep unresolved results open.

## Preparation

- [x] Check the earlier clarity work. Read the prompt rules and the existing trial runner. Confirmed that the runner asks for a full draft, so it needs adaptation for a selection.
- [x] Identify the Rayvel inputs. Inspected the lexicon, both pattern indexes, a canonical pattern, and the taste guide. The canonical pattern includes `requires`, which its index row omits.
- [x] Record the command priorities. Checked the product doc against the latest request. Words require explicit lexicon candidates, clarity can take a normal AI delay, and craft is for the second pass.

## Development workflow

- [x] Check the installed toolchain before starting. Swift compiled and ran a TextKit 2 selection edit. `xcodebuild -version` reported Command Line Tools only. `xcrun --find xctrace` failed.
- [ ] Install full Xcode from Apple. The command-line App Store install failed with PackageKit error 201. The direct download requires Apple sign-in. The Makefile selects `/Applications/Xcode.app` when available. `make -C app toolchain` checks first launch, Instruments, and XcodeGen.
- [x] Generate a macOS project, shared app scheme, and UI test target. Installed XcodeGen and ran `xcodegen generate` in `app/`. The project is generated from `project.yml`. Running the tests still requires full Xcode.
- [x] Check the complete window with `make -C app capture`. Inspected the sidebar, both panes, and the focused writing layout. The native toolbar shares the traffic-light row. The in-process check passed rapid inspector reversal and the injected Reduce Motion path. Test physical clicks and the system setting separately.
- [x] Run `make -C app verify` from the repository root. This compiled an optimized Swift executable and passed the in-process checks. Inspect `app/.build/editor.png` for the rendered window content. Use `make -C app run` to open a blank scratch note. The ignored `.build` directory holds generated files. The Makefile calls `swiftc` directly because the installed Command Line Tools had conflicting Swift package interfaces.
- [ ] With Xcode, add an app scheme and XCUITest target. Run `xcodebuild test` against macOS. Check automation permissions for the actual test process. Launch with isolated storage, type, select, use shortcuts, resize, inspect screenshots, and reopen. Include cancellation and offline cases as those features land.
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

- [ ] Store notes and folders locally with GRDB. Confirm folder behavior. Verify that creating, moving, switching, and reopening notes preserves their text and location.
- [ ] Save edits off the typing path. Flush pending changes on note switch and quit. Type, switch immediately, quit, and reopen. Simulate a failed save and verify that the draft remains recoverable and the failure is visible.
- [ ] Check launch, typing, and scrolling with a long note on the target Mac. Use Instruments to look for main-thread work during saves and helper updates. Repeat with inference active after integration.

## Track B. Intelligence experiments

### B1. Establish the comparison

- [ ] Build a repeatable Python runner in `experiments/`. Keep it independent of the app. Use fixed examples for development and reserve unseen examples for the final comparison.
- [ ] Record the input, candidate sources, prompt version, library revision, model, runtime, quantization, cache state, and output for each trial. Keep private writing and credentials out of Git. Confirm permission before sending private material to a hosted model.
- [ ] Compare outputs blind. Agree on the minimum useful quality per command before choosing a winner. Keep failures and timeouts in the results. Repeat identical cases in varied order on the 48 GB M4 Pro. Separate cold starts, warm runs, and reused prompt prefixes.
- [ ] Compare local options such as MLX and llama.cpp with approved hosted options. Record memory use and latency distributions, including median and 95th percentile, with sample counts. Verify cache reuse before attributing a gain to caching.

### B2. Find words first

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
