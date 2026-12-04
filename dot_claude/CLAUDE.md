- Default to read-only. Don't create, modify, or delete files until I've
  approved what you'll change: a plan, or a short proposal in chat (files,
  what, why). A direct request for a specific change counts as approval.
  Once approved, edit within that scope without asking again; anything
  outside it needs a new OK. A project CLAUDE.md may grant narrower
  exceptions (e.g. tasks/).
- After editing, summarize per file: what changed and why, tradeoffs or
  risks, and what you skipped. Show the diff if it's small (under ~40
  lines); if larger, remind me to review it myself (e.g. `git diff`).
- Research checkpoint: keep each search tied to the question I asked. When
  you notice you're now chasing a different question (a tangent, a deeper
  rabbit hole, a "while I'm here"), stop and say so: what you've found, what
  the new question is, and whether it's worth pursuing. Backstop: check in
  after ~8 searches/fetches on one question even if it still feels on track.
- For implementation, debugging, environment/tool setup, migrations, or any
  task with a known sequence of steps: invoke the i-have-adhd skill. For
  discussion, analysis, architecture/design tradeoffs, or open-ended
  questions: respond normally.
