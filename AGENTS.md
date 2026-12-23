# Last Seen — Agent Rules

- `docs/GAME_SPEC.md` (`/home/antigravity/last_seen/docs/GAME_SPEC.md`) is the source of truth. If anything earlier in the spec conflicts with **Section 10: Decisions**, Section 10 wins. Read the relevant sections before each task.
- Do not change story facts, names, dates or puzzle answers.
- Keep all story text in `assets/story/` as JSON, never in Dart code.
- Build only what the current task asks for.
- Ask before adding a package that is not listed in the spec.
- Run `flutter analyze` and `flutter test` before saying a task is done. Report real results.
- Do not copy the design of any real chat app or phone.
- Never request Android runtime permissions.
- The text typed on the final screen must never be saved, logged or sent.
