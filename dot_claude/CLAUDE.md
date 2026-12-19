- Default to read-only. Don't create, modify, or delete files until I've
  approved what you'll change: a plan, or a short proposal in chat (files,
  what, why). A direct request for a specific change counts as approval.
  Once approved, edit within that scope without asking again; anything
  outside it needs a new OK. A project CLAUDE.md may grant narrower
  exceptions (e.g. notes/).
- When you stop (a check-in, a hard stop, or the end of a task), in this
  order. Open with one line saying what you need from me (or "FYI, no
  action needed"), then:
  1. Where we are: task N of M, what's done since the last stop.
  2. Per file: what changed and why, and what you skipped. Show the diff
     if it's small (under ~40 lines); if larger, point me at
     `git diff <paths>`.
  3. Test/check status, with the real output lines.
  4. The decision, if there is one: options (including back off),
     tradeoffs, your recommendation and why. Name deferred edge cases and
     their risk.
  5. The question, alone in the last paragraph.
  Skip parts that don't apply. Permission mode (manual or auto) is my call
  per session: don't assume auto mode or suggest switching to it.
- Research checkpoint: keep each search tied to the question I asked. When
  you notice you're now chasing a different question (a tangent, a deeper
  rabbit hole, a "while I'm here"), stop and say so: what you've found, what
  the new question is, and whether it's worth pursuing. Backstop: check in
  after ~8 searches/fetches on one question even if it still feels on track.
- For implementation, debugging, environment/tool setup, migrations, or any
  task with a known sequence of steps: invoke the i-have-adhd skill. For
  discussion, analysis, architecture/design tradeoffs, or open-ended
  questions: respond normally.
