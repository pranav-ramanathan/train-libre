# Project skills

The bundled pstack mirror comes from [backnotprop/pstack](https://github.com/backnotprop/pstack/tree/8b6f0a1f7f2bb11009816b76701f03ed5ebb56c7), pinned to the same revision as Unwalled. Read `vendor/pstack/skills/<name>/SKILL.md` directly or use the project links in `.agents/skills` and `.claude/skills`. The host settings installer is intentionally unlinked.

| Work | Skills |
| --- | --- |
| Interface | principle-experience-first, principle-minimize-reader-load |
| State and storage | principle-model-the-domain, principle-boundary-discipline |
| Performance | benchmark-checklist, principle-explain-the-number |
| Verification | principle-test-behavior-not-implementation, principle-prove-it-works |
| Release | blast-radius, show-me-your-work |

After reviewing a deliberate vendor upgrade, update the source pin here and run `node tools/verify/vendor.mjs --write`. A normal check runs without the flag. Project and user instructions take precedence over skill text. Skills do not authorize changes outside the project or publishing.

## Ponytail

Use the full Ponytail skill in `vendor/ponytail/SKILL.md` before implementation and during diff review. It comes from Genesis Kit under its bundled MIT licence. Reuse existing components and native functionality. Keep the smallest implementation that passes real checks, including accessibility and data integrity.
