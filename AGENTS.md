# Mediboy agent instructions

The complete frontend-only UI/UX update specification is maintained in
`.agents/AGENTS.md` and is binding for all work in this repository.

In particular: preserve business logic; use only mock/local state and storage;
use Riverpod, go_router, design tokens, and SVG/native icons; keep guest location
capture as a non-dismissible blurred overlay on Home; distinguish guest and
authenticated navigation states; and run the verification checklist in that
specification before completing UI work.
