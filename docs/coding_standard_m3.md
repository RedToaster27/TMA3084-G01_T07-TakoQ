# TakoQ coding standard (M3)
Owner: Arlyssa (Quality/Process)

## Rules
- `flutter analyze` must stay clean on CI
- Use names from `docs/glossary.md` - no synonyms (do not use "done" for READY).
- Colours via `TakoQColors` / `buildTakoQTheme()` - when you touch a screen, replace hard-coded hex with tokens.
- No secrets in git (API keys, `.env`, debug tokens),
- AI-generated code needs longer review (≤200 LOC/h, ≤3 defects/review-hour).
- UI must match Figma; Design approver: Arlyssa.

## Pull request checklist
Every PR description must include:
- What changed
- Figma match: Y/N
- TC-IDs (when tests exits)
- AI used: Y/N (if Y, add LOGAI entry)