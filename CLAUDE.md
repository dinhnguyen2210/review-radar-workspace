# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this directory is

This is a **workspace repo** ([`review-radar-workspace`](https://github.com/dinhnguyen2210/review-radar-workspace), private) holding the two ReviewRadar repos as **git submodules** (split from the `review-radar` monorepo on 2026-07-07):

- `review-radar-backend/` — NestJS + Prisma + PostgreSQL + Redis/BullMQ API (its own git repo, submodule)
- `review-radar-frontend/` — Next.js App Router + TailwindCSS + React Query (its own git repo, submodule)

**Each repo has its own CLAUDE.md — read it before working inside that repo.** They carry the per-repo commands, architecture, and known traps; this file only covers what spans both.

ReviewRadar is a multi-channel review management MVP for Vietnamese F&B businesses: syncs Google & Facebook reviews into one inbox, drafts AI replies (Vietnamese), posts them back, alerts on bad reviews. Most comments/docs are in Vietnamese — keep new comments in Vietnamese. Neither repo has a Prettier config; match existing style by hand.

**Naming rule (English only, both repos):** directory names, file names, route slugs, and code identifiers (variables, functions, classes, components, types) must be in **English**. Vietnamese belongs only in comments, docs/content, and UI strings. (Frontend: the legacy `/huong-dan` slug permanently redirects to `/guide`.)

**Git rules:** code changes are committed inside the individual repo directory — a change that touches both sides means two commits in two repos. The root repo only commits submodule pointer updates and workspace files (this file, `.claude/agents/`, `template/`, `review_output/`): after committing in a subrepo, run `git add <submodule-dir>` + commit at the root. Always push the subrepo **before** pushing the root repo (so the pointer never references an unpushed commit). Clone elsewhere with `git clone --recurse-submodules`.

## Per-repo agents (how work is divided here)

**Workflow (chốt 2026-08-01): do code changes directly from the root session; do NOT auto-spawn the builder agents.** Spawn any subagent only when the user explicitly asks for it (e.g. asking to run a reviewer). When editing a repo directly from the root session, still obey that repo's scope rules below and read its own CLAUDE.md first. Four subagents remain defined in `.claude/agents/` at this root for that on-request use:

- `backend-agent` — all changes inside `review-radar-backend/`; never edits the frontend.
- `frontend-agent` — all changes inside `review-radar-frontend/`; never edits the backend (may read `CONTRACT-API.md`/`openapi.json` and copy `openapi.json` over when doing contract sync).
- `backend-reviewer` / `frontend-reviewer` — **review-only** (never edit repo code): run them (on explicit request) after a change is finished or before merge; they report findings against the repo's common review rules plus the project checklists in `template/checklist/` (`backend/CHECKLIST-BACKEND.md`, `frontend/CHECKLIST-FRONTEND.md`, `other/CHECKLIST-OTHER.md`; `CHECKLIST-AUDIT.md` is the index). Each review run clones `template/checklist/index.html` to `review_output/REVIEW-<scope>-<YYYY-MM-DD>.html`, fills `REVIEW_META`/`REVIEW_STATE` in the clone, and ticks only the items actually verified as passing — `review_output/` is the only place reviewers may write. Fixes are applied directly from the root session, never through a reviewer.

**Merging a full review (root session's job):** when both reviewers run in the same pass, the root session builds `review_output/REVIEW-full-<YYYY-MM-DD>.html` from the template: take `be`-group ticks from the backend file, `fe`-group ticks from the frontend file, and tick a `both`-group item **only if it is ticked in both files** (a reviewer's tick on a `both` item only asserts its own repo's side). Item ids (`"<group>-<item>"`) are identical across clones of the same template version, so the merge is a per-key AND/union over the two `REVIEW_STATE` objects.

The root session does the work itself: split a cross-repo task into a backend part and a frontend part, edit each repo directly (backend first when the API contract changes, then propagate the new `openapi.json` to the frontend side per the contract-sync steps below), and verify both repos' checks pass. Read each repo's own CLAUDE.md before editing inside it.

## Cross-repo API contract sync (the reason this workspace exists)

The repos only talk over HTTP REST + JWT. The contract source of truth is `review-radar-backend/docs/CONTRACT-API.md`; the sync between repos is **manual** — CI in each repo only checks its own generated artifact and cannot detect a forgotten copy step.

After any backend API shape change, do all of this in one pass:

1. Update `review-radar-backend/docs/CONTRACT-API.md` in the same change.
2. In the backend: `npm run openapi:gen`, commit `openapi.json`.
3. Copy `openapi.json` from the backend root to the frontend root (having both repos side by side here makes this a plain file copy).
4. In the frontend: `npm run types:gen`, commit both `openapi.json` and `src/types/api.gen.ts`.

Details in `review-radar-backend/docs/SHARED-TYPES-STRATEGY.md`. Never hand-edit `frontend/src/types/api.gen.ts` — the backend owns every enum and shape.

## Running the full stack locally

- Backend: `npm run start:dev` in `review-radar-backend/` — port 4000, all routes prefixed `/api`. Or `docker compose up --build` for API + Postgres + Redis (the sync worker runs inside the API process; there is no standalone worker).
- Frontend: `npm run dev` in `review-radar-frontend/` — port 3000, expects the API on 4000. `NEXT_PUBLIC_API_URL` must include the `/api` prefix.
- Tests: backend `npm test` (Jest); frontend has no unit tests — `npm run lint` and `npm run typecheck` are the checks.

## Cross-cutting traps (documented per-repo, easy to violate from the other side)

- `Review.status` is `unanswered/answered/ignored`. Since backend `efdcf70` (2026-07-11) the `ListReviewsDto.status` filter matches the DB enum. The frontend now filters **server-side**: it sends `status` as a query param (`src/lib/api/reviews.ts`) and includes it in the React Query key (`src/app/(dashboard)/reviews/page.tsx`) — the earlier client-side approach is gone.
- There are two intentionally different `plan` enums (`OrgPlan` = `free/basic/pro` vs `BillingPlan` = `free/pro/business`) — do not merge them.
- Facebook connections take a **post URL**, not a page; `pfbid...` share links are unparseable by design. Don't "fix" either side to accept them.
