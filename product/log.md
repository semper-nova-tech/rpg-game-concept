# Product log

Append-only. One entry per approved PRD and per finished run, written by the distill
step (`skills/orchestrate-feature/references/distill.md`). Never edit an earlier entry;
a correction is a new entry that names the one it corrects.

`D-` and `Q-` IDs are scoped to their feature slug. Outside that PRD, cite them as
`<feature-slug> D-<id>`.

List entries with `grep "^## \[" product/log.md`.
