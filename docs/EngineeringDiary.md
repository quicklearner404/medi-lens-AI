# Engineering Diary

This document records the day-to-day progress of MediLens AI.

The goal is to document not only what was built, but also the engineering decisions, lessons learned, mistakes, and open questions throughout development.

---

# Day 1

**Date:** July 5, 2026

## Working Hours

10:00 AM – 6:00 PM (planned)

---

## Objectives

- Define the project vision.
- Research OCR.
- Design a high-level architecture.
- Learn how authentication works.
- Set up project documentation.

---

## What I Learned

### Product Design

- A project should begin by identifying the target users and their pain points before writing code.
- A PRD helps define the project's goals, MVP, and future roadmap.

---

### OCR

Today I learned how classical OCR works.

Key stages include:

- Image preprocessing
- Character recognition
- Post-processing

I also learned that modern OCR systems such as Google Vision primarily rely on deep learning instead of handcrafted feature extraction.

An important realization was that OCR is still valuable even with multimodal LLMs because OCR produces structured text that can be searched, stored, and analyzed efficiently.

---

### Authentication

Today I finally understood the difference between:

- Authentication (Who are you?)
- Authorization (What are you allowed to do?)

I also learned why passwords should not be sent with every API request.

Using the carnival wristband analogy helped me understand why JWT tokens exist.

Firebase Authentication issues JWTs after successful login, and the backend verifies these tokens before processing requests.

---

### Software Architecture

I designed the first draft of MediLens' architecture.

Key decisions include:

- Flutter frontend
- FastAPI backend
- Firebase Authentication
- Separate OCR, RAG, and LLM services
- Service-oriented architecture

One important lesson was that the frontend should communicate only with the backend rather than calling AI services directly.

---

## Engineering Decisions

Current decisions:

- Flutter for mobile development.
- FastAPI for backend.
- Firebase Authentication for user authentication.
- OCR before RAG for Version 1.
- Printed prescriptions only for MVP.
- Handwritten prescriptions planned for future releases.

---

## Open Questions

Questions to research later:

- How Firebase verifies JWTs.
- Role-Based Access Control (RBAC).
- PostgreSQL vs MongoDB.
- Offline synchronization.
- Local vs encrypted cloud storage.
- Deployment strategy.
- Best OCR library for printed prescriptions.

---

## Challenges

One challenge today was understanding how the backend knows who is making each API request.

After reasoning through the problem instead of searching online immediately, I understood why JWTs exist.

---

## Reflection

Today's biggest takeaway was that software engineering is about understanding problems before choosing technologies.

Rather than memorizing concepts, I tried to reason through them first and then validated my understanding.

---

## Next Session Goals

- Create GitHub repository.
- Organize documentation.
- Initialize Flutter project.
- Initialize FastAPI backend.
- Build first API endpoint.
---

# Day 2

**Date:** November 23, 2026

## Rethinking the scope

Before writing more code I went back to the original problem. I stopped an SSRI because nobody explained what it was or that stopping suddenly causes withdrawal. That problem is about **medicines on a prescription**, not about accounts, roles or databases.

So for Version 1 I cut:

- Firebase Authentication, PostgreSQL and user roles
- Lab reports
- An LLM generating medical explanations

Version 1 only reads printed prescriptions, identifies each medicine, and explains it using official sources. Without accounts or a server-side database, no patient data has to be stored or protected on a server. Everything I cut is still a valid idea for later.

---

## Directions parser

The first real piece of the backend turns prescription shorthand into plain English:

`Tab Esita 10mg 1+0+1 x 5/7 PC` → "1 tablet, twice a day (morning and night), after meals, for 5 days."

### What it handles

- Latin frequency codes: OD, BD, TDS, QID, q8h, HS, SOS/PRN, stat
- The dose-slot notation used by doctors in Pakistan: `1+0+1`, `½-0-0`
- Fraction durations: `x 5/7` (days), `x 2/52` (weeks), `x 3/12` (months)
- Meal timing: AC / PC / empty stomach
- Telling the strength (`20mg`) apart from the dose (`1 cap`)

### Decisions

- **Conservative over clever.** If a field can't be read, it stays empty and the app says "not specified". A wrong frequency on a medicine is worse than no frequency.
- **Unequal slots don't get a single dose.** For `2+0+1` the parser records the times but not a dose, because "2 tablets" would be wrong at night.
- **Pure Python, no network.** The parser is the part I can test exhaustively, so it has no dependencies.

### Tests

27 test cases, including the exact sentence shown to the user for common prescriptions. Writing the expected sentences first made me decide how the app should actually speak to patients.

---

## Continuous integration

I added a GitHub Actions workflow that installs the backend and runs the tests on every push and pull request that touches `backend/`.

The parser will keep growing as I meet new prescription styles, and each new rule can quietly break an old one. With CI, every change is checked against all the earlier cases automatically, so I find out from a red check rather than from a wrong instruction on someone's screen.

---

## Identifying medicines with RxNorm

To explain a medicine I first need to know exactly which one it is. I'm using **RxNorm** from the US National Library of Medicine: every drug has a stable ID (RxCUI), and brands are linked to their ingredients, so "Augmentin" becomes amoxicillin + clavulanate.

### The surprise

RxNorm's approximate search always returns *something*, even for names it doesn't know. Testing it with medicines prescribed in Pakistan:

| Written | RxNorm's top match |
|---|---|
| Concor (bisoprolol, a heart medicine) | **Concord grape juice** |
| Esita (an escitalopram brand) | **a cosmetic SPF kit** |
| Risek (omeprazole) | an unrelated product |

If I had simply taken the top result, the app would have confidently explained the wrong thing. For a medical app that is the worst possible failure.

### What I did

- **Similarity check.** A candidate is accepted only if its name is at least 80% similar to what was written. Typos still work ("omeprazol" → omeprazole at 0.95, "Augmentn" → Augmentin at 0.94), while the bad matches above score far lower and are rejected.
- **International names.** RxNorm uses US names, so "paracetamol" returns nothing; it is "acetaminophen" there. I added a small mapping of international to US names (paracetamol, salbutamol, co-amoxiclav and others).
- **Local brand list.** Many Pakistani brands simply aren't in RxNorm, so there is a small brand → generic list. It is deliberately short, and every entry has to be checked against the pack or the DRAP drug registry. When a brand isn't known, the app says so and asks the user. It never guesses.

### Testing without the internet

The tests replay **real recorded RxNorm responses** (`scripts/record_rxnorm_fixtures.py`), so they run offline in CI and don't depend on an external service being up. If a test ever makes a request that wasn't recorded, it fails loudly instead of quietly going to the network.

### Open question

Escitalopram, the medicine that started this project, is sold here under brand names RxNorm doesn't know. Growing the local brand list reliably, from a trustworthy source, is the part I still need to solve.

---

## Explaining each medicine from official sources

Once a medicine is identified, the app needs to explain it. I decided early that **nothing medical will be generated**. Every sentence the user sees comes from an official source, with a link to it.

### Sources

- **MedlinePlus** (US National Library of Medicine): a short summary written for patients, e.g. "Escitalopram is used to treat depression… It is in a class of antidepressants called SSRIs." That is exactly the sentence I never got.
- **FDA drug labels** (openFDA / DailyMed): what the medicine is approved for, the boxed warning, and the label's key warnings.

### The "don't stop suddenly" flag

This is the feature the whole project is really about. For escitalopram, the FDA label says:

> Discontinuation syndrome: When discontinuing escitalopram, reduce dosage gradually whenever possible…

The app pulls that sentence out and shows it separately and prominently.

Getting this right took several rounds of testing against real labels:

- **First attempt:** any mention of "withdrawal" counted. For alprazolam it picked a sentence about *newborns* of mothers taking the drug, instead of the boxed warning that stopping suddenly "can be life-threatening". Sentences about neonates are now excluded, and explicit instructions (taper, gradually, abrupt) win over passing mentions.
- **False positive:** metformin's label says "gradual dose escalation", which is about *starting* the medicine. A sentence now has to mention stopping (discontinue, cessation, dose reduction) **and** how (gradually, taper, abrupt).
- **Older label format:** bisoprolol's label doesn't use the newer summary layout, so its "Abrupt Cessation of Therapy" warning was missed at first. Stopping a beta-blocker suddenly can cause a heart attack, so this one really mattered. The search now falls back to the full warnings text.
- **Wrong product:** prednisolone matched an *eye-drop* label at first. Oral labels are now preferred, because prescriptions are mostly tablets and syrups.

After these changes the flag appears for escitalopram, sertraline, alprazolam, clonazepam, bisoprolol, propranolol and prednisolone, and not for paracetamol, omeprazole, metformin or co-amoxiclav.

### Choosing the right label

openFDA returns many labels per medicine, including combination products ("acetaminophen, dextromethorphan, phenylephrine"). I pick the label whose active ingredients match exactly, preferring oral prescription labels and the most recent version. If only combination products exist, the app shows nothing from the label rather than describing a different product.

### Tests

Seven cases replayed from recorded real responses, including the alprazolam and metformin traps above and a made-up medicine name that must return nothing.

---

## Reading the whole prescription

Text recognition gives back every printed line: the doctor's letterhead, qualifications, clinic phone number, patient name and age, date, diagnosis, the medicines, and "Follow up after 4 weeks". Only the medicine lines matter here.

### How it works

- A **medicine line** starts with a dosage form (Tab, Cap, Syp, Inj, Drops…), optionally after numbering like `1.`, `3)` or `Rx`.
- The **written name** is everything between the form and the first word that starts the directions: a number (`20mg`, `120mg/5ml`, `1+0+0`), a frequency code (`OD`, `TDS`) or words like "after"/"for". Names that contain digits but start with a letter, like "Vitamin D3", survive.
- **Directions on the next line.** Doctors often write the name on one line and the dosing underneath:

  ```
  2. Tab Xanax 0.25mg
     0+0+1 x 2/52 at night
  ```

  A line that contains only directions is attached to the medicine above it.

### A bug the tests caught

My first rule for "this word starts the directions" only recognised plain strengths like `20mg`, so a syrup written as `Calpol 120mg/5ml` came out with the name "Calpol 120mg/5ml". The simpler rule (any word starting with a digit begins the directions) handles every strength format I've seen.

### Tests

A realistic test prescription with a letterhead, patient details (including numbers like age, date and blood pressure, which must not be mistaken for medicines), four medicines in different numbering styles, and a follow-up note.

---

## A crash I only found by running the real server

All the tests passed, but the first time I ran the actual API on a sample prescription it crashed. The cause was **Calpol**, the paracetamol syrup almost every child here has had. RxNorm still offers "Calpol" as a search result, but that entry was **retired in 2013**, and retired entries come back with empty details. My code assumed the details were always there.

### Fixes

- Retired entries are now skipped, and the lookup moves on to the next good candidate (or reports the medicine as unrecognised).
- Calpol is on the local brand list (→ paracetamol).
- A test reproduces RxNorm's exact behaviour for a retired entry.

The lesson for me: tests built only from recorded "good" responses can't catch the bad responses I haven't seen yet. Running the real thing with realistic input is part of testing, not an optional extra.

---

## The API

Everything now comes together behind one endpoint:

`POST /analyze` with the text of a prescription returns one card per medicine:

- what was written, and which medicine it was matched to
- the directions as a plain-English sentence
- the MedlinePlus summary, approved uses and warnings, with sources
- the "don't stop suddenly" warning when the label has one
- a `needs_review` list for anything the user should double-check

Every response also carries a disclaimer that this is not medical advice.

### Decisions

- **Text only, never the photo.** The app reads the prescription on the phone and sends only the text. Nothing is stored on the server.
- **Unrecognised doesn't mean useless.** If a brand isn't recognised (like Esita), the card still explains the directions, because those don't depend on knowing the medicine, and asks the user to check the generic name with a pharmacist.
- **Ask, don't assume.** A match below 90% name similarity is shown with "Read as X. Please confirm."
- **Failures belong on the card, not as an error page.** If RxNorm or openFDA is down, the card says so and the request still succeeds, so one slow service doesn't hide the rest of the prescription.

### Tests

API tests run a five-medicine prescription through the full pipeline using recorded responses, plus empty, oversized and "database offline" cases. All 65 backend tests pass.

---

# Day 3

**Date:** November 23, 2026

## An evaluation set

The unit tests show that individual rules work. They don't tell me how well MediLens reads a whole prescription it hasn't seen. For that I need an evaluation set: prescriptions with known correct answers, and a score.

### Where the correct answers come from

The most important rule: **the answers must not come from MediLens itself.** If I ran the system and saved its output as "expected", the evaluation would only check the code against itself.

So `evaluation/generate_cases.py` builds prescriptions from a hand-written catalogue. For every name I wrote down the true active ingredients (Augmentin → amoxicillin + clavulanate, salbutamol → albuterol in RxNorm's naming). The generator then assembles prescriptions and records the answer for each medicine.

### What's in it

50 prescriptions, 174 medicines:

- letterheads, qualifications, patient details, dates, diagnoses and footers, all of which must be ignored
- numbering styles (`1.`, `2)`, `-`, none) and form spellings (Tab, Tab., TAB, Tablet, Cap, Syp)
- directions on the same line or on the line below (30 prescriptions)
- shorthand (`1+0+1`, `BD`, `q8h`, `x 2/52`) **and plain English** that doctors also write ("twice daily", "three times a day", "1 tab morning and night"), some of which I know the parser doesn't handle yet
- **15 typos** (a dropped or doubled letter)
- **real brands MediLens can't know** (Esita, Arinac): the right behaviour is to say "not recognised"
- **invented names** (Zorbex, Nuvamax, Klortiva): matching these to any real medicine would be the worst possible error

The generator is seeded, so the same 50 cases come out every time.

### Limits

These cases test *reading*, not medicine. The combinations aren't clinically realistic (azithromycin as a capsule twice daily), and every case is clean printed text. Text recognition errors from photos come later. I also wrote both the generator and the parser, so some of my own blind spots will be in both. Real prescriptions will eventually be the real test.

---

## The first score

`evaluation/run.py` runs every prescription through MediLens and compares the result with the answers. Medicine identification has three outcomes, because they are not equally bad:

- **correct**: matched to the true ingredients
- **abstained**: "not recognised". Safe, but the user gets no help.
- **wrong**: matched to a different medicine. This is the dangerous one.

For invented names, the only correct outcome is "not recognised". Directions are scored field by field (times per day, dose, slots, timing, duration, as needed).

RxNorm responses are recorded (`--record`), so the evaluation replays offline and gives the same numbers every time.

### Baseline

| Metric | Value |
|---|---|
| Medicine lines detected | 99.4% |
| Known names identified correctly | 86.0% |
| **Wrong matches** | **2** |
| Invented names matched to a real medicine | 0 of 11 |
| Medicines fully correct | 68.4% |

### What failed, by cause

1. **The 2 "wrong matches" are co-amoxiclav.** The medicine was right, but the combination came back as a single ingredient called "amoxicillin / clavulanate" instead of two. That also means the FDA label search would fail for it.
2. **Very common brands are unrecognised:** Brufen (7 times), Amoxil (5), Ponstan (2). RxNorm still lists them, but as retired entries, the same problem as Calpol. Typos of brands on my local list (Disprn, Cocor, Calpl) also fail, because that list only matches exact names.
3. **Parser gaps:** "three times a day", "1 tab morning and night" and "one tablet" aren't understood. A syrup dose like "5 ml" printed without a strength is mistaken *for* the strength. Directions on the next line that start with a word ("three times a day…") aren't attached to their medicine.
4. **Some failures are bugs in my answer key.** The generator writes lines like "Cap Concor 1 tab BD" and then expects the unit "capsule". It also says "one tablet at night" has no timing, while the parser reads "at night" as bedtime, which is reasonable.

Esita and Arinac being "not recognised" is the **correct** behaviour. I have no data on them, and saying so is better than guessing.

Next: fix the answer key first, so the score measures MediLens and not my generator, then fix the system problems one at a time, measuring each.

---

## Fixing my answer key first

Before changing MediLens, I fixed the two bugs in the evaluation itself, so that every remaining failure is a real problem with the system:

- Directions now use the word for the form that was actually prescribed ("1 cap BD" under a capsule, "1 tab BD" under a tablet).
- "one tablet at night" is now expected to be read as bedtime.

The random sequence is unchanged, so these are the same 50 prescriptions with corrected answers. Fully correct medicines went from 68.4% to 71.8%, and timing from 96% to 100%, without touching MediLens. That is a good reminder that an evaluation can be wrong too, and that a score is only as trustworthy as its answer key.

---

## Fix 1: combination medicines

Co-amoxiclav is one name for two medicines, amoxicillin and clavulanate. RxNorm stores names like this as a "multiple-ingredient" concept, and my code treated that concept as a single ingredient called "amoxicillin / clavulanate". The identity was right, but the ingredient list was wrong, and searching FDA labels for "amoxicillin / clavulanate" finds nothing.

Combination concepts are now split into their real ingredients, the same way brands like Augmentin already were.

| | Before | After |
|---|---|---|
| Wrong matches | 2 | **0** |
| Known names identified | 86.0% | 87.3% |
| Fully correct | 71.8% | 72.4% |

---

## Fix 2: brands RxNorm has retired

Brufen, Amoxil and Ponstan are among the most prescribed brands in Pakistan, and all three came back "not recognised". RxNorm still lists them, but only as retired entries, the same problem I first met with Calpol. I added them to the local brand list (→ ibuprofen, amoxicillin, mefenamic acid).

| | Before | After |
|---|---|---|
| Known names identified | 87.3% | 94.9% |
| Fully correct | 72.4% | 78.2% |
| **Wrong matches** | 0 | **2** |

The score went up, but so did the number that matters most. Both new wrong matches are Ponstan: mefenamic acid was matched to **meclofenamic acid**, a different painkiller. I'm committing this step as it is so the problem is visible in the history, and fixing it next.

---

## Fix 3: one letter apart, different medicine

**Mefenamic acid** (Ponstan) and **meclofenamic acid** are different painkillers whose names are 90% similar, well above my 80% threshold. Worse, RxNorm's approximate search for "mefenamic acid" returns *only* meclofenamic acid: the same concept five times, once per source database, so the right one never even appears as a candidate.

### What I changed

- **Exact name lookup first.** RxNorm finds mefenamic acid immediately by name. Approximate search is now only a fallback for names it can't find.
- **More approximate candidates** (25 instead of 5), so duplicate entries from different source databases can't crowd out the right concept.
- **Every spelling-corrected match asks the user to confirm.** Before, only matches below 90% did. After this case, I don't trust any similarity threshold to tell medicines apart on its own. "omeprazol" → omeprazole still works, but the card now says *Read as "omeprazole". Please confirm.*

### A wrong assumption the tests caught

I first marked anything found by RxNorm's name lookup as "exact". The tests failed because that lookup *normalises* spelling: it finds omeprazole for "omeprazol". A match is now exact only if the medicine's real name equals what was written.

| | Before | After |
|---|---|---|
| **Wrong matches** | 2 | **0** |
| Known names identified | 94.9% | 96.2% |
| Fully correct | 78.2% | 79.3% |

This is the bug I'm most glad the evaluation found. Without it, a patient prescribed Ponstan would have been shown information about a different drug, with official-looking sources.

---

## Fix 4: syrup doses

"Syp Brufen 5ml SOS" came out with no dose at all. The parser's idea of a *strength* included plain volumes, so when a syrup had no strength printed, the dose ("5 ml") was taken as the strength and then ignored.

A strength is now an amount of drug, optionally per volume ("120mg/5ml"); a volume on its own is a dose.

| | Before | After |
|---|---|---|
| Dose field | 86.8% | 92.3% |
| Fully correct | 79.3% | 82.2% |

---

## Fix 5: directions written in plain English

Plenty of doctors don't use Latin shorthand. The evaluation's plain-English cases showed the parser didn't understand:

- "three times a day", "2 times a day", "thrice daily"
- "one capsule", "two tablets" (number words as the dose)
- "1 tab morning and night" (times of day as words)
- directions on the next line starting with a word ("three times a day x 3 weeks") weren't attached to their medicine, and "Cap metformin three times a day" was read as a medicine called "metformin three times a"

All four are handled now.

| | Before | After |
|---|---|---|
| Times per day | 91.1% | 100% |
| Slots | 86.0% | 100% |
| Medicine lines detected | 99.4% | 100% |
| Fully correct | 82.2% | 93.7% |

### What 100% does and doesn't mean

Every direction field now scores 100% on this set, but I have to be honest with myself about it: I fixed the parser *while looking at these same 50 prescriptions*. The score shows that MediLens handles the phrasings I thought of; it doesn't show how it does on phrasings I didn't think of. Real prescriptions, and later a held-out set written by someone else, are the real test.

---

## Fix 6: typos in local brand names

The last failures on known names were slips like "Disprn", "Cocor" and "Calpl". RxNorm can't help with these brands, and my local list only matched exact names.

The local list now also accepts a close spelling (at least 80% similar), but only as the **last resort**, after RxNorm has found nothing, and the match always asks the user to confirm. I checked the case I worried about most: none of the 11 invented names (Zorbex, Nuvamax, Klortiva) got matched to anything.

| | Before | After |
|---|---|---|
| Known names identified (incl. typos) | 96.2% | **100%** |
| Invented names refused | 11 / 11 | 11 / 11 |
| Wrong matches | 0 | 0 |
| Fully correct | 93.7% | 97.1% |

The remaining 2.9% are Esita and Arinac, real brands MediLens has no data on. "Not recognised, please ask your pharmacist" is the right answer there until the brand list grows from a reliable source.

## Where the evaluation took me

| Step | Fully correct | Wrong matches |
|---|---|---|
| Baseline | 68.4% | 2 |
| Answer key fixed | 71.8% | 2 |
| Combination medicines split | 72.4% | 0 |
| Retired brands added | 78.2% | **2** |
| Exact names first, confirm the rest | 79.3% | 0 |
| Syrup doses | 82.2% | 0 |
| Plain-English directions | 93.7% | 0 |
| Local brand typos | 97.1% | 0 |

The most valuable thing the evaluation did wasn't raising the score. It caught the step where the score went *up* and safety went *down*.

---

## Making the evaluation a gate

The evaluation now runs in CI after the unit tests (`python evaluation/run.py --check`) and fails the build if:

- there is **any** wrong match (the limit is 0, not "no worse than before")
- any invented name is matched to a real medicine
- detection, identification, fully-correct or any direction field drops below the scores recorded in `evaluation/baseline.json`

The safety limits are absolute on purpose. A change that raises the overall score while adding one wrong match should never be mergeable, which is exactly what happened with the retired brands today.

To check the gate does its job, I temporarily lowered the name-similarity threshold from 0.8 to 0.5 in a throwaway copy and ran it:

```
REGRESSION wrong matches: 6 (allowed 0)
REGRESSION known_name_accuracy: 0.994 < baseline 1.000
REGRESSION fully_correct: 0.966 < baseline 0.971
```

So the 0.8 threshold isn't arbitrary any more: loosening it produces six wrong medicines, and CI would stop it.

---

# Day 4

**Date:** December 2, 2026

## Starting the app properly

The `frontend/` folder was still the Flutter template: a counter app called "frontend", with project folders for Linux, macOS and Windows. Before building screens I cleaned it up:

- renamed the app to **MediLens** everywhere (Android app ID `com.medilens.app`, iOS bundle ID, web title)
- removed the desktop platform folders. MediLens is a phone app, and these generated C++ files were also why GitHub listed the repository's main language as C++.
- replaced the counter with a minimal app shell and a theme, plus a test that the app opens

### A small decision

The newest Flutter release marks `package:flutter/material.dart` as deprecated in favour of a separate Material package. I'm keeping the standard import for now: the separate package needs that newest Flutter version, and I want the app to build on the slightly older versions most machines and tutorials still use. It's a single import to change later.

---

## The app's data model and API client

The app needs Dart versions of the backend's cards (`lib/models/analysis.dart`) and a small client for `POST /analyze` (`lib/services/api_client.dart`).

### Testing against a real response

The model tests read a **real response from the backend**, generated by running the API on a sample prescription, not a JSON file I typed by hand. If I ever rename a field on one side and forget the other, this test fails instead of the app silently showing blanks. The sample covers every kind of card: a medicine with a "don't stop suddenly" warning (Lexapro), an unrecognised brand (Esita), a spelling-corrected match that asks for confirmation ("omeprazol"), and a syrup taken only when needed (Calpol).

### Errors people can understand

Network failures, timeouts and server errors become a sentence the app can show as it is ("Could not reach MediLens. Check your internet connection and try again."), never a stack trace.

### Privacy, again

The client sends only the prescription's text. Text recognition happens on the phone, so the photo never leaves it.

---

## The medicine card

This is the screen that matters most, so I designed it around what a patient should notice first:

1. **"Don't stop this medicine suddenly"** in a red banner at the top, quoting the official label's own words. If I'd had this card for my SSRI, this is the line I needed.
2. **Anything to double-check** in amber: an unrecognised name, or "Read as omeprazole. Please confirm."
3. **How you were told to take it**: the plain-English directions, with the original line underneath so the user can compare it with the paper.
4. **What it is** (MedlinePlus) and **what it's approved for** (FDA label).
5. **Warnings from the label**, collapsed by default, because a wall of warnings scares people more than it informs them.
6. **Sources** as buttons that open MedlinePlus and DailyMed.

The disclaimer sits at the end of the list, and an empty result explains what to check ("Medicine lines usually start with Tab, Cap or Syp") instead of showing a blank screen.

### Testing

Widget tests render the real backend response and check that the red banner appears only on Lexapro, that Esita shows "Not recognised" but still shows its directions, and that the confirmation note appears for "omeprazol". One test first failed because the list builds cards lazily as you scroll, so it found 3 of the 4 cards; the test now scrolls to each one.

---

## Typing a prescription

The first complete path through the app: **Home → type or paste → "Explain my medicines" → cards**.

- The text screen is built to be shared with the camera. When a photo is read, the same screen opens with the recognised text filled in and the title "Check the text", so the user always checks what was read before it's analysed. A misread letter in a medicine name is exactly what can turn one drug into another.
- "Try an example" fills in a sample prescription, so anyone can try the app without having one to hand.
- While waiting, the button says "Reading your medicines…". Errors appear as a sentence under the text box, not a pop-up that disappears.
- The disclaimer is on the home screen as well as under the results.

### Testing

Widget tests drive the whole path with a fake server: the example prescription is sent and the cards appear (including Lexapro's red banner); empty text is stopped before any request is made; a network failure shows "Could not reach MediLens…".

---

## Scanning a prescription

The home screen now offers **Scan a prescription** (camera) and **Choose a photo** (gallery), next to typing.

- **Text recognition runs on the phone** with Google's ML Kit, which works offline. Only the recognised text is ever sent to the server; the photo stays on the phone. This was the main privacy decision from the start.
- **Recognised text always goes to "Check the text" first.** One misread letter can turn one medicine into another (I saw this with mefenamic and meclofenamic acid), so the user checks and corrects the text before anything is analysed.
- If no text can be read, the app says what to try ("good light, the whole prescription in the frame") instead of showing an empty screen.
- On the web there is no on-device text recognition, so those buttons are hidden and typing still works.

### Testing

The camera and the text recognizer are passed into the home screen, so the tests use a fake photo and a fake reader: the recognised text opens for checking, an unreadable photo shows the advice, cancelling the camera does nothing, and the web version only offers typing.

I can't test real photos here; that needs a phone. Testing on a real device, with real prescriptions in different lighting, is the next important step.

---

## Building the Android app in CI

A GitHub Actions workflow now runs on every change to the app: `flutter analyze`, the widget tests, and a release build of the Android APK, uploaded as a downloadable artifact. I install it on my phone from there.

The backend address is set at build time from a repository variable (`MEDILENS_API_URL`), so the same code can point at a local server during development or at the deployed API, without editing code.

---

## Deploying the API

`render.yaml` describes the backend for Render's free plan: install the package from `backend/`, start uvicorn, and check `/health`. I tested the exact build command in a fresh Python 3.12 environment first. A clean `pip install .` includes the local brand and synonym lists, and the server starts and answers a real prescription.

The free plan sleeps when idle, so the first request after a while takes about a minute. That's fine for a demo, and the app's 60-second timeout and "taking too long" message cover it.

---

## Rewriting the README

The old README described the original plan: Firebase, PostgreSQL, RAG and lab reports. It now describes what actually exists: the problem and why I'm building it, screenshots of the app, the safety decisions, the evaluation with its limits stated plainly, how to run and deploy it, and what's still missing. The original PRD and architecture documents stay, labelled as the larger plan that Version 1 deliberately narrowed.

---

## The API is live

The backend now runs on Render's free plan at **https://medilens-api.onrender.com**, in the US East region. I chose it over a server closer to Pakistan because the phone makes one request, while the server makes several requests per medicine to RxNorm, openFDA and MedlinePlus, which are all in the US. A three-medicine prescription takes about 3 seconds end to end.

The app now uses this address by default, so the APK built by CI works on a phone straight away. The `MEDILENS_API_URL` variable can still point a build somewhere else.

---

## Fixing the first APK build

The first CI run passed analyze and the tests, but failed when building the APK: *"Your project's Gradle version (8.14.0) is lower than Flutter's minimum supported version of 9.3.1."* I had created the project with Flutter 3.41, and CI installs the latest stable release, which is 3.50.

My first idea was to pin CI to 3.41. That doesn't work, because the ML Kit text recognition package I use needs Dart 3.12, and only Flutter 3.50 includes it. So I moved the Android build forward instead. I generated a blank Flutter 3.50 project and compared its Android files with mine. Then I copied over what changed: Gradle 9.5, Android Gradle Plugin 9.3.1, Kotlin 2.4.20, and the new `kotlin { compilerOptions }` block in place of `kotlinOptions`. I kept my own application ID, and removed the template's TODO comments while I was in the file.

The Gradle upgrade got the build further, but it then stopped at R8, the step that shrinks the release APK. The ML Kit plugin has code that can load the Chinese, Devanagari, Japanese and Korean text recognisers, and those libraries aren't in the app because prescriptions here are printed in English. R8 treats the missing classes as an error. This is a known issue with the plugin. I added a `proguard-rules.pro` that tells R8 those four packages are intentionally absent, and nothing else.

The next run got past R8 and failed in Android lint instead. Lint crashed on `List.removeLast()`, a method that only exists in Java 21, and CI was still installing Java 17. The new Android Gradle Plugin runs its tools on Java 21, so the workflow now installs that. The app's own code still targets Java 17 bytecode, which every supported Android version runs.
