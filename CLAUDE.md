# Snack Shack

A mobile web app for parent volunteers who run an after-lunch snack table at an elementary school in BC, Canada. It counts the cash at each sale, handles purchases, occasional stock counts and reimbursements, and shows simple insights.

## Read first

1. `docs/HANDOFF.md`: background, every screen, every business rule. **Source of truth.**
2. `CONTEXT.md`: the glossary. Use its words; avoid the ones it lists under _Avoid_.
3. `docs/adr/`: why things are the way they are, and ideas that were rejected. Don't reintroduce rejected ideas without asking.
4. `docs/DATA_MODEL.md` + `supabase/migrations/`: the schema (tested draft).
5. `docs/prototype/`: clickable prototype and screenshots. Match its flows and wording, not its code.
6. GitHub issues: the build is broken into `ready-for-agent` tickets with native blocking; take any ticket whose blockers are closed. Open questions are `needs-info` issues with working assumptions.

## Picking up work

1. Find the next ticket: open `ready-for-agent` issues whose blockers are all closed (`gh issue list --label ready-for-agent`, then check each with `gh issue view <n>`; the "Blocked by" section and GitHub's native dependencies agree). The first is #2 (scaffold).
2. Read the ticket, the HANDOFF sections and ADRs it cites, and `CONTEXT.md` for wording.
3. Build the ticket end to end (database, UI, tests), meet every acceptance criterion, then close it with a short comment.
4. Hit an undecided question? Check the `needs-info` issues for a working assumption; use it and note it in the ticket. If none exists, open a `needs-info` issue rather than guessing.

## Stack

Vite + React + TypeScript (strict), shadcn/ui + Tailwind, `lucide-react`, TanStack Query, TanStack Router or React Router, react-hook-form + zod, Supabase (Postgres, Auth, Realtime, Storage, Edge Functions, Cron), Resend (or similar) for email, vite-plugin-pwa for home screen install (no offline queue, ADR-0012), pnpm. Tests: pgTAP, Vitest, Playwright. Check current versions when scaffolding; don't pin from docs.

## Rules

- **Money is integer cents; stock is pieces.** Never use floats for money in the database. Format only at the edge.
- **Business maths lives in Postgres** (views and functions). The UI reads views and calls functions. If you need a new calculation, add a view or function with a pgTAP test.
- **Stock is an append-only ledger** (`stock_movements`). Never update or delete a movement; add a correction.
- **Sale day phase changes only through the database functions** (open and close a sale day; see `docs/DATA_MODEL.md`). Show their error messages to the user as-is.
- **Client-generated UUIDs** for anything a retry could repeat (purchases). Cash count writes need none: each sets one keyed row to an absolute value.
- **Database types are generated, never hand-written.** Every migration ships in the same commit as the `pnpm db:sync` output (`src/lib/database.types.ts` and `supabase/schema.sql`); `pnpm db:reset` runs it for you, and CI fails if either file is stale. In TypeScript, derive from `Tables<'…'>`, `TablesInsert<'…'>` and `Enums<'…'>`; a view model may narrow a view's nullable columns, but its field types must still come from the generated row type.
- **UI copy:** Canadian English (colour, centre, cheque) with "-ize" endings. Use the `CONTEXT.md` words (sale day, open count, close count, left in box, revenue, deposit, change float, stock count). Keep copy short and plain.
- **Mobile first:** touch targets 44–48 px, one-handed use, light and dark mode, tabular numbers.
- Every button sets its own text colour (a dark-panel inheritance bug happened in the prototype).
- Don't commit secrets. Only `.env.example` is tracked.

## Commands (after the scaffold ticket)

```bash
pnpm dev                 # app
pnpm exec supabase start # local Supabase
pnpm db:reset            # apply migrations + seed, then db:sync
pnpm db:sync             # regenerate database.types.ts + schema.sql (run after any migration)
pnpm exec supabase test db # pgTAP tests (money and stock rules)
pnpm test                # Vitest
pnpm test:e2e            # Playwright
pnpm lint && pnpm typecheck
```

## Agent skills

### Issue tracker

GitHub Issues on calvincchan/snack-shack (gh CLI). See `docs/agents/issue-tracker.md`.

### Triage labels

Default five: needs-triage, needs-info, ready-for-agent, ready-for-human, wontfix. See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: root `CONTEXT.md` + `docs/adr/`. See `docs/agents/domain.md`.
