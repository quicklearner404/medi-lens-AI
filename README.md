# MediLens

[![Backend](https://github.com/quicklearner404/medi-lens-AI/actions/workflows/backend.yml/badge.svg)](https://github.com/quicklearner404/medi-lens-AI/actions/workflows/backend.yml)
[![App](https://github.com/quicklearner404/medi-lens-AI/actions/workflows/app.yml/badge.svg)](https://github.com/quicklearner404/medi-lens-AI/actions/workflows/app.yml)

**Photograph a prescription and understand every medicine on it:** what it is, how your doctor told you to take it, and what to watch out for, explained only from official drug information, with sources.

I was once prescribed an SSRI without understanding what it was, and stopped it abruptly after two months. The withdrawal was bad, and the label says exactly that: *reduce the dose gradually*. Nobody told me. MediLens is the tool I needed then.

![MediLens home screen, a medicine card with the stop-gradually warning, and further cards](docs/images/app_screens.png)

## What it does

For each medicine on a printed prescription, MediLens shows:

- **How you were told to take it**, in plain English. `Tab Lexapro 10mg 1+0+0 x 1 month` becomes *"1 tablet, once a day (morning), for 1 month."* It understands Latin shorthand (OD, BD, TDS, q8h, SOS), the `1+0+1` dose-slot notation used in Pakistan, durations like `x 2/52`, and plain English.
- **What it is**, from MedlinePlus (US National Library of Medicine).
- **What it's approved for and its warnings**, from the FDA drug label.
- **"Don't stop this medicine suddenly"** as a red banner, quoting the label, for medicines that must be tapered (SSRIs, benzodiazepines, beta-blockers, steroids).
- **Anything to double-check:** unrecognised names, or *"Read as omeprazole. Please confirm."*

## Safety by design

- **Nothing medical is generated.** Every sentence comes from MedlinePlus or an FDA label, with a link. There is no LLM.
- **Never guess a medicine.** RxNorm's fuzzy search always returns a candidate, even for brands it doesn't know ("Concor" → *Concord grape juice*), so matches are checked for name similarity. Exact names are looked up first, because two different drugs can be one letter apart (*mefenamic* vs *meclofenamic* acid). Any spelling-corrected match asks the user to confirm.
- **The user checks the text.** Text read from a photo is always shown for correction before analysis.
- **Private by default.** Text recognition runs on the phone; only the text is sent to the API, and nothing is stored. No accounts.

## Evaluation

50 synthetic printed prescriptions (174 medicines) with hand-written answers: letterheads to ignore, typos, plain-English directions, real brands MediLens can't know, and invented names that must never match. It runs in CI and **fails the build on any wrong medicine match**.

| | Result |
|---|---|
| Wrong medicine matches | **0** |
| Invented names matched to a real medicine | **0 of 11** |
| Known names identified (including 15 typos) | 158 of 158 |
| Real but unknown brands reported as "not recognised" | 5 of 5 |
| Medicines fully correct (identity and every direction field) | 97.1% |

The path from a 68.4% baseline, including a step where the score went up while safety went down, is in [`docs/EngineeringDiary.md`](docs/EngineeringDiary.md) and the commit history.

**Limits:** these are clean printed texts, and I improved the parser while looking at them, so they show the phrasings I anticipated. Real prescription photos, handwriting and local brands outside the small brand list are the open problems.

## How it works

```
Flutter app (Android)
  camera / gallery → on-device text recognition (ML Kit) → user checks the text
  → POST /analyze (text only)

FastAPI backend
  prescription.py  find medicine lines, separate name from directions
  directions.py    shorthand → structured fields → plain-English sentence
  rxnorm.py        written name → RxNorm concept → ingredients
                   (local Pakistani brand list, international → US names,
                    exact name first, similarity check, retired concepts skipped)
  druginfo.py      MedlinePlus summary + FDA label (uses, boxed warning,
                   key warnings, stop-gradually sentence), with sources
```

## Running it

**Backend**

```bash
cd backend
pip install -e ".[dev]"
pytest                                # 79 tests, offline (recorded API responses)
python evaluation/run.py --check      # the evaluation gate
uvicorn medilens.api:app --reload     # http://localhost:8000/docs
```

**App**

```bash
cd frontend
flutter pub get
flutter test
flutter run --dart-define=API_URL=http://10.0.2.2:8000   # Android emulator → local backend
```

Every change builds an installable APK in GitHub Actions (**App** workflow → artifact `medilens-apk`) that talks to the deployed API at https://medilens-api.onrender.com. Set the repository variable `MEDILENS_API_URL` to point builds somewhere else.

**Deploying the API:** the API runs on Render's free plan at https://medilens-api.onrender.com (`/docs` for the interactive API). `render.yaml` describes the same setup as a Blueprint. The free plan sleeps when idle, so the first request after a while can take up to a minute.

## Status

- ✅ Backend, evaluation set and CI gate
- ✅ Android app: scan or type, check the text, medicine cards
- ⏳ Testing with real prescription photos on a phone
- Later: handwriting, more local brands from a verified source, Urdu directions, reminders

`docs/ProductRequirements.md` and `docs/Architecture.md` record the original, larger plan (accounts, database, lab reports, RAG). Version 1 deliberately narrowed it; the reasons are in the engineering diary.

**MediLens is not medical advice.** Ask your doctor or pharmacist before starting, stopping or changing a medicine.
