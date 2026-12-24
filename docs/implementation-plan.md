# Newbie Detaxtive Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the updated **Newbie Detaxtive** web game ("ต้องเสียภาษีหรือไม่"), real-time TV Display Board, and Admin Back Office backed by Supabase (PostgreSQL + RPC + RLS + Realtime + Storage).

**Architecture:** Single-page Vue 3 + Vite + TypeScript application sharing a typed domain layer (`src/lib/tax.ts` for client-side preview matching the PostgreSQL RPC calculation) and talking exclusively to Supabase RPCs for game logic so answers (`is_taxable`, explanations, tax forms) remain hidden until submission. Phaser.io renders the interactive main gameplay scene (drag/swipe folder, net-income bar with red flag, 3 evidence cards, cat-boss feedback), while Vue handles onboarding, tutorial, unified review template, checklist PNG export/share, TV board, and Back Office CRUD.

**Tech Stack:** Vue 3, Vite, TypeScript, Tailwind CSS, Phaser.io, Chart.js (`vue-chartjs`), `html-to-image` (or `html2canvas`), Supabase (PostgreSQL 8 tables, RPC, RLS, Auth, Storage, Realtime), Vitest (unit tests).

**Spec:** `/Users/kanyakorn/.gemini/antigravity/brain/fba33d19-f50b-4e0b-b7f4-686bf7cdbe31/newbie-detaxtive-spec-updated.md`

---

## Global Constraints

- **Project scaffold:** Create inside `/Users/kanyakorn/.gemini/antigravity/scratch/newbie-detaxtive` (recommend user sets it as active workspace before implementation).
- **Tax rule:** Default `tax_threshold = 150000` THB; `net_income > 150000` → `is_taxable = true` (`เสียภาษี`); `net_income <= 150000` → `is_taxable = false` (`ไม่ต้องเสียภาษี`). Net income clamps at `0`.
- **Shared expense cap:** Income sources with `expense_cap_group = '40_1_2'` (`40(1)` and `40(2)`) share a combined cap of `100000` THB.
- **Swipe direction:** Left = `เสียภาษี` (`true`); Right = `ไม่เสียภาษี` (`false`).
- **Evidence cards:** 3 cards per case, **optional** to open, openable in any order, each deducts once only (re-flipping does not double-deduct).
- **Net income bar:** No numeric labels on the bar; red flag fixed at **50%** width representing `150000` THB.
- **Case pool & draw rule:** Pool of `15` cases (`C01–C15`); each round draws `5` unique active cases: **1** with `is_multi_income = true` + **4** with `is_multi_income = false`, containing at least 1 taxable and 1 non-taxable case, in shuffled order.
- **Timer & credibility:** `40` seconds per case; opening global `โพยนักสืบ` does **not** pause the timer; wrong answer or timeout deducts `20%` credibility; `เวลารวมที่ใช้` sums active play time across the 5 cases only (capped at `40s`/case).
- **Departments:** `100%` (`แผนกสืบสวนคดีพิเศษ`), `80%` (`แผนกปฏิบัติการภาคสนาม`), `60%` (`แผนกรวบรวมหลักฐาน`), `<= 40%` (`แผนกนักสืบภาษีฝึกงาน`).
- **Checklist cap:** Max `7` sub-items total across steps 1–3 per checklist group.
- **Reference copy:** `*อ้างอิงเนื้อหาจากข้อมูลของกรมสรรพากร (www.rd.go.th) จัดทำขึ้นเพื่อประโยชน์ในการศึกษาเท่านั้น*` and NIT policy copy stored once in `game_settings`.

## Review Focus

1. **Multi-income shared cap (`40(1)` + `40(2)`):** Case with e.g. `40(1)` `150,000` (raw 50% = `75,000`) + `40(2)` `120,000` (raw 50% = `60,000`) must cap combined expense at `100,000`, **not** `135,000` — test pinned in Task 1 and Task 2.
2. **Boundary `net_income === 150000`:** Exactly `150,000` THB must evaluate to `is_taxable = false` (`ไม่ต้องเสียภาษี`), while `150,001` evaluates to `true` — test pinned in Task 1.
3. **High-income bar scaling & double-flip:** A case starting at `600,000` THB must visually move leftward when each card flips (without pinning at 100% for multiple flips), and flipping Card 1 twice must only deduct once — test pinned in Task 4.
4. **Double-tap `รายงานตัวเข้าแผนก` & TV moderation:** Tapping `รายงานตัวเข้าแผนก` twice must emit one TV welcome event and keep one completed session (`reported_in_at` set once); hiding a player (`ปุ่มดวงตา`) must remove them from TV without erasing Dashboard stats or triggering a welcome overlay — test pinned in Task 2 and Task 7.
5. **Back Office delete guardrail & historical snapshot:** Deleting a case that would leave `< 1` multi-income, `< 1` taxable, `< 1` non-taxable, or `< 5` active cases must be rejected server-side; editing a case after a session completes must not alter that session's `case_snapshot` — test pinned in Task 2 and Task 8.

---

## File Structure

- `supabase/migrations/0001_schema.sql` — All 8 tables (`cases`, `case_income_sources`, `evidences`, `checklist_groups`, `checklist_items`, `game_sessions`, `session_answers`, `game_settings`) + RLS policies.
- `supabase/migrations/0002_rpc.sql` — PostgreSQL functions (`recompute_case_totals`, `start_game`, `submit_answer`, `report_in`, `admin_soft_delete_case`, `get_dashboard_stats`, `get_display_board`).
- `supabase/seed.sql` — Seed `game_settings`, 6 checklist groups, and 15 pilot/real cases (including Case 1 `105,000` THB tutoring and multi-income cases).
- `src/lib/types.ts` — Shared TypeScript interfaces matching Supabase tables & RPC payloads.
- `src/lib/tax.ts` — Pure tax calculation (`calculateCaseTax`), bar width mapping (`mapAmountToBarPercent`), and checklist validation helpers (shared by UI preview & tests).
- `src/lib/supabase.ts` — Supabase client initialization.
- `src/stores/gameStore.ts` — Session persistence (`localStorage`), active round state, flipped cards tracker, timer tracking, API calls.
- `src/components/CheatSheetModal.vue` — Global `โพยนักสืบ` pop-up reading from `game_settings`.
- `src/components/CaseReviewCard.vue` — Unified Answer Review content template (used by Mode A mid-game and Mode B post-game tabs).
- `src/components/ChecklistCard.vue` — Exportable 3-step checklist card (`html-to-image` PNG export + Web Share API with download fallback).
- `src/game/MainGameScene.ts` — Phaser.io scene (folder drag/swipe, red-flag net income bar animation, 3 evidence cards, cat paws).
- `src/views/OnboardingView.vue` — Welcome, Job Application, Cut Scenes, Mission Letter.
- `src/views/TutorialView.vue` — 4-step spotlight tutorial matching new UI (with Step 2 spotlight fix and Step 4 `≤ 40%` + `4/4` dots).
- `src/views/GameView.vue` — Hosts `MainGameScene`, top HUD (`ความน่าเชื่อถือ`, `40 s`, `โพยนักสืบ`), Cat-Boss Result Card, Mode A Review modal.
- `src/views/SummaryView.vue` — Internship summary book + `รายงานตัวเข้าแผนก` + Mode B Review tabs + Checklist view.
- `src/views/DisplayBoardView.vue` — Public read-only 4-department TV board + Realtime Welcome Overlay queue.
- `src/views/admin/*.vue` — Admin Login, Layout/Sidebar, Dashboard, Case Management & Detail, Case Add/Edit Form (multi-income + auto-preview), Checklist Management (accordion inline edit), Global Settings (`โพยนักสืบกลาง`), Users Overview & Modal, Display Board Control.
- `tests/` — Vitest unit tests (`tax.test.ts`, `gameStore.test.ts`, `checklist.test.ts`, `displayQueue.test.ts`).

---

### Task 1: Project Scaffold, Types & Pure Tax Calculation Engine

**Files:**
- Create: `package.json`, `vite.config.ts`, `tsconfig.json`, `tailwind.config.js`
- Create: `src/lib/types.ts`
- Create: `src/lib/tax.ts`
- Test: `tests/tax.test.ts`

**Interfaces:**
- Produces:
  - `IncomeSourceInput`: `{ income_type: string; gross_amount: number; calc_mode: 'percent' | 'fixed'; calc_rate?: number; calc_cap?: number; calc_amount?: number; expense_cap_group?: '40_1_2' | null }`
  - `TaxCalcResult`: `{ total_gross_income: number; total_expense_deduction: number; personal_allowance: number; other_deduction: number; net_income: number; is_multi_income: boolean; is_taxable: boolean }`
  - `calculateCaseTax(sources: IncomeSourceInput[], personalAllowance: number, otherDeduction: number, threshold?: number): TaxCalcResult`
  - `mapAmountToBarPercent(currentAmount: number, totalGrossIncome: number, threshold?: number): number`
  - `getDepartment(credibility: number): { key: 'special' | 'field' | 'evidence' | 'intern'; label: string; approved: boolean }`

- [ ] **Step 1: Scaffold Vue 3 + Vite + TS + Tailwind + Vitest project inside `/Users/kanyakorn/.gemini/antigravity/scratch/newbie-detaxtive`**

Run: `npm create vite@latest newbie-detaxtive -- --template vue-ts` (in `/Users/kanyakorn/.gemini/antigravity/scratch`), install `tailwindcss`, `@supabase/supabase-js`, `phaser`, `chart.js`, `vue-chartjs`, `html-to-image`, `pinia`, `vue-router`, and `-D vitest @vue/test-utils jsdom`.

- [ ] **Step 2: Write failing unit tests in `tests/tax.test.ts`**

Test assertions:
- Case 1 (single `40(2)`, `105000`, `50%` cap `100000`, single `60000`, other `0`) → `total_expense_deduction === 52500`, `net_income === 0`, `is_taxable === false`, `is_multi_income === false`.
- Multi-income shared cap (`40(1)` `150000` + `40(2)` `120000`, both `50%`, `expense_cap_group: '40_1_2'`, personal `60000`, other `0`) → `total_gross_income === 270000`, `total_expense_deduction === 100000` (capped, not `135000`), `net_income === 110000`, `is_multi_income === true`, `is_taxable === false`.
- Boundary `net_income === 150000` → `is_taxable === false`; `net_income === 150001` → `is_taxable === true`.
- `mapAmountToBarPercent`: `0 → 0`, `105000 → 35`, `150000 → 50`, `600000` (with gross `600000`) → `100`, `450000` (with gross `600000`) → strictly between `50` and `100`.
- `getDepartment`: `100 → special/approved`, `80 → field/approved`, `60 → evidence/approved`, `40 → intern/not approved`, `0 → intern/not approved`.

- [ ] **Step 3: Run tests to verify failure**

Run: `npx vitest run tests/tax.test.ts`
Expected: FAIL (module `../src/lib/tax` not found).

- [ ] **Step 4: Implement `src/lib/types.ts` and `src/lib/tax.ts`**

Implement `calculateCaseTax`, `mapAmountToBarPercent` (red flag fixed at `50%`, `upper_span = Math.max(threshold, totalGrossIncome - threshold)`), and `getDepartment`.

- [ ] **Step 5: Run tests to verify pass**

Run: `npx vitest run tests/tax.test.ts`
Expected: PASS (all assertions).

- [ ] **Step 6: Commit**

```bash
git add -A && git commit -m "feat: scaffold project and add pure tax calculation engine"
```

---

### Task 2: Supabase Schema (8 Tables), RLS & Game/Admin RPCs

**Files:**
- Create: `supabase/migrations/0001_schema.sql`
- Create: `supabase/migrations/0002_rpc.sql`
- Create: `supabase/seed.sql`

**Interfaces:**
- Produces PostgreSQL RPCs:
  - `start_game(p_player_name text, p_avatar_key text) -> jsonb` (returns `{ session_id, settings, cases: [5 items without is_taxable/tax_explanation/tax_form/filing_reason] }`)
  - `submit_answer(p_session_id uuid, p_case_id uuid, p_submitted_taxable boolean | null, p_time_spent_sec integer) -> jsonb` (returns `{ is_correct, credibility_after, review: { ...full reveal + breakdown } }`)
  - `report_in(p_session_id uuid) -> jsonb` (idempotent; sets `reported_in_at` once, returns `{ department, total_time_sec, credibility, reviews: [5], checklists: [...] }`)
  - `admin_soft_delete_case(p_case_id uuid) -> void` (raises exception if pool drops below `5` active, `< 1` multi-income, `< 1` taxable, or `< 1` non-taxable)
  - `get_dashboard_stats(p_from timestamptz, p_to timestamptz) -> jsonb`
  - `get_display_board() -> jsonb` (public read-only, filters `reported_in_at IS NOT NULL AND is_visible_on_tv = true`)

- [ ] **Step 1: Author `0001_schema.sql` with all 8 tables and RLS**

Tables: `cases`, `case_income_sources`, `evidences` (`slot_order` 1–3 unique per case), `checklist_groups`, `checklist_items` (trigger enforcing max `7` items per group), `game_sessions` (`reported_in_at`, `is_visible_on_tv`, `is_deleted`), `session_answers` (`case_snapshot jsonb`, unique `(session_id, case_id)`), `game_settings` (singleton row). Enable RLS: block anonymous SELECT on `cases`, `case_income_sources`, `evidences`, `game_sessions`, `session_answers`; allow authenticated admin full access.

- [ ] **Step 2: Author `0002_rpc.sql` with triggers and RPC functions**

Implement:
- `recompute_case_totals(case_id)` summing `case_income_sources` with shared `100000` cap on `expense_cap_group = '40_1_2'`, computing `total_gross_income`, `total_expense_deduction`, `net_income`, `is_multi_income`, `is_taxable` using `game_settings.tax_threshold`.
- `start_game`: picks `1` multi-income + `4` single-income active cases, retries draw until both `true` and `false` `is_taxable` appear, shuffles order, omits answer fields from payload.
- `submit_answer`: clamps `p_time_spent_sec` to `[0, 40]`, deducts `20` credibility on wrong/`null` timeout, stores `case_snapshot` JSONB.
- `report_in`: idempotent update (`WHERE reported_in_at IS NULL`).
- `admin_soft_delete_case`: pool-balance guardrail.
- `get_display_board`: `100%` ordered by `total_time_sec ASC`; `80%`, `60%`, `<= 40%` return latest `4` rows + exact department totals.

- [ ] **Step 3: Author `supabase/seed.sql`**

Seed singleton `game_settings` (cheat sheet copy, NIT 2570 copy, `www.rd.go.th` reference, `tax_threshold = 150000`), `6` checklist groups (≤ 7 items each), and `15` cases (`C01–C15`), starting with **Case 1 (`ก้อง`, 22, `"ปีนี้ทั้งปีสอนได้ 105,000 บาท ต้องเสียภาษีไหมครับ?"`)** plus at least `2` multi-income cases and balanced taxable/non-taxable cases.

- [ ] **Step 4: Verify SQL syntax and logic**

Run against local Supabase CLI (`supabase db reset`) or verify SQL migration checks; verify `start_game` omits `is_taxable`, returns 1 multi-income + 4 single-income + mixed taxable/non-taxable, `admin_soft_delete_case` rejects unsafe deletes, and `report_in` is idempotent.

- [ ] **Step 5: Commit**

```bash
git add supabase/ && git commit -m "feat: add 8-table schema, RLS, tax RPCs, and 15-case seed"
```

---

### Task 3: Game Store, Onboarding & 4-Step Tutorial

**Files:**
- Create: `src/lib/supabase.ts`
- Create: `src/stores/gameStore.ts`
- Create: `src/views/OnboardingView.vue`
- Create: `src/views/TutorialView.vue`
- Create: `src/components/CheatSheetModal.vue`
- Test: `tests/gameStore.test.ts`

**Interfaces:**
- Consumes: `src/lib/types.ts`, `start_game`, `submit_answer`, `report_in`
- Produces: `useGameStore()` with `startNewGame(name, avatar)`, `flipCard(slot: 1|2|3)`, `submitCurrentAnswer(taxable: boolean | null, elapsedSec: number)`, `reportIn()`, `currentRemainingAmount` (computed from `total_gross_income` minus flipped cards), `persistSession()` / `restoreSession()`

- [ ] **Step 1: Write failing unit tests in `tests/gameStore.test.ts`**

Verify:
- `flipCard(1)` deducts Card 1 once; calling `flipCard(1)` again does **not** deduct again.
- `currentRemainingAmount` clamps at `0` (Case 1: `105000 - 52500 - 60000 === 0`).
- `persistSession()` + `restoreSession()` resumes exact `currentCaseIndex`, `credibility`, and `flippedSlots` after reload.

- [ ] **Step 2: Run tests to verify failure**

Run: `npx vitest run tests/gameStore.test.ts`
Expected: FAIL.

- [ ] **Step 3: Implement `gameStore.ts`, `CheatSheetModal.vue`, `OnboardingView.vue`, and `TutorialView.vue`**

Ensure `TutorialView.vue` implements all 4 steps verbatim from spec (Step 1 `โพยนักสืบ`, Step 2 cards + net-income bar with **expanded spotlight covering the bar & red flag**, Step 3 swipe left/right, Step 4 warning `40% หรือต่ำกว่า (≤ 40%)` + `4/4` dot indicator + `เริ่มเลย!`). `CheatSheetModal.vue` reads from `gameStore.settings` (single global source).

- [ ] **Step 4: Run tests to verify pass**

Run: `npx vitest run tests/gameStore.test.ts`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add src/ tests/gameStore.test.ts && git commit -m "feat: add game store, onboarding, global cheat sheet, and 4-step tutorial"
```

---

### Task 4: Main Gameplay Scene (Phaser.io), Net Income Bar & Result Feedback

**Files:**
- Create: `src/game/MainGameScene.ts`
- Create: `src/views/GameView.vue`

**Interfaces:**
- Consumes: `useGameStore()`, `mapAmountToBarPercent()`, `CheatSheetModal.vue`, `CaseReviewCard.vue` (Task 5)
- Produces: Route `/play`

- [ ] **Step 1: Implement `src/game/MainGameScene.ts`**

Render: desk background, draggable case folder with client avatar/name/age/occupation/question, side swipe arrows (`ปัดซ้าย เสียภาษี` / `ปัดขวา ไม่เสียภาษี`), net-income progress bar (no numeric labels, red flag fixed at 50% width, smooth tween on card flip using `mapAmountToBarPercent`), 3 optional flip cards (`หลักฐานชิ้นที่ 1–3`) calling `onFlipCard(slot)` once per card, orange/navy cat paws, and cat-boss correct (confetti)/wrong (red stripe) animations.

- [ ] **Step 2: Implement `src/views/GameView.vue`**

Top HUD: credibility bar (`ความน่าเชื่อถือ: X%`), `40 s` countdown (continues running when `CheatSheetModal` is open; auto-submits `null` at `0s`), `โพยนักสืบ` button. Show Case Result card (`ดูเฉลย` opens `CaseReviewCard` in Mode A; `เคสถัดไป` / `ดูสรุปผลการฝึกงาน` advances).

- [ ] **Step 3: Build & manual smoke test**

Run: `npm run build`
Expected: clean TypeScript + Vite build with no errors. Verify manually with Case 1 (`105000` starts left of flag) and a high-income case (`600000` visibly shrinks leftward on every card flip; re-flipping does not deduct again).

- [ ] **Step 4: Commit**

```bash
git add src/game/ src/views/GameView.vue && git commit -m "feat: add Phaser main gameplay scene with red-flag net income bar"
```

---

### Task 5: Unified Answer Review Template & Checklist Export/Share

**Files:**
- Create: `src/components/CaseReviewCard.vue`
- Create: `src/components/ChecklistCard.vue`
- Create: `src/views/SummaryView.vue`
- Test: `tests/checklist.test.ts`

**Interfaces:**
- Consumes: `useGameStore()`, `html-to-image`
- Produces:
  - `CaseReviewCard` props: `{ review: CaseReview; mode: 'single' | 'tabs'; onNext?: () => void; onViewChecklist?: () => void }`
  - `ChecklistCard` props: `{ checklist: ChecklistGroup; avatarUrl: string; onBack: () => void; onHome: () => void }`
  - Helper `exportOrShareChecklist(el: HTMLElement, fileName: string, action: 'save' | 'share')` (Web Share API with file, download fallback)

- [ ] **Step 1: Write failing test in `tests/checklist.test.ts`**

Test:
- `CaseReviewCard` renders identical tax breakdown, NIT 2570 copy, `tax_form`, and `www.rd.go.th` reference in both `single` and `tabs` modes.
- `single` mode hides Case 1–5 tabs & `ดูเช็คลิสต์`; `tabs` mode shows both.
- `exportOrShareChecklist` falls back to download when `navigator.canShare` returns `false`.

- [ ] **Step 2: Run test to verify failure**

Run: `npx vitest run tests/checklist.test.ts`
Expected: FAIL.

- [ ] **Step 3: Implement `CaseReviewCard.vue`, `ChecklistCard.vue`, and `SummaryView.vue`**

Ensure `SummaryView.vue` covers: Internship Summary Book (`APPROVED` / `NOT APPROVED`), `รายงานตัวเข้าแผนก` (disabled while submitting, idempotent RPC), transition cut scene, `"รายงานตัวเข้าแผนกสำเร็จ!"`, Mode B tabs review, and Checklist view with **Back + Home** icons on top right and `บันทึกภาพ` / `แชร์ภาพ` buttons.

- [ ] **Step 4: Run test to verify pass**

Run: `npx vitest run tests/checklist.test.ts`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add src/components/CaseReviewCard.vue src/components/ChecklistCard.vue src/views/SummaryView.vue tests/checklist.test.ts && git commit -m "feat: add unified review template, summary flow, and PNG checklist export"
```

---

### Task 6: Public TV Display Board & Realtime Overlay Queue

**Files:**
- Create: `src/lib/displayQueue.ts`
- Create: `src/views/DisplayBoardView.vue`
- Test: `tests/displayQueue.test.ts`

**Interfaces:**
- Consumes: `get_display_board()`, Supabase Realtime channel on `game_sessions`
- Produces: Route `/display`, FIFO queue class `OverlayQueue`

- [ ] **Step 1: Write failing test in `tests/displayQueue.test.ts`**

Verify two simultaneous `report_in` arrivals enqueue and display sequentially (FIFO) without dropping either player; moderation hide/delete events remove player from displayed list **without** enqueueing a welcome overlay.

- [ ] **Step 2: Run test to verify failure**

Run: `npx vitest run tests/displayQueue.test.ts`
Expected: FAIL.

- [ ] **Step 3: Implement `displayQueue.ts` and `DisplayBoardView.vue`**

Render 4 departments (`100%` with crown on `#1`, other 3 showing latest `4` players) + `นักสืบในแผนกทั้งหมด: X คน` summary + sequential Welcome Overlay (`"ยินดีต้อนรับนักสืบหน้าใหม่"`). Subscribe to Supabase Realtime updates (arrival on `reported_in_at` set, removal on `is_visible_on_tv = false` or `is_deleted = true`).

- [ ] **Step 4: Run test to verify pass**

Run: `npx vitest run tests/displayQueue.test.ts`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add src/lib/displayQueue.ts src/views/DisplayBoardView.vue tests/displayQueue.test.ts && git commit -m "feat: add real-time TV display board and queued welcome overlay"
```

---

### Task 7: Back Office Core (Auth, Layout, Dashboard, Users & TV Control)

**Files:**
- Create: `src/views/admin/AdminLoginView.vue`
- Create: `src/views/admin/AdminLayout.vue`
- Create: `src/views/admin/DashboardView.vue`
- Create: `src/views/admin/UsersView.vue`
- Create: `src/views/admin/DisplayControlView.vue`

**Interfaces:**
- Consumes: Supabase Auth, `get_dashboard_stats`, `game_sessions`, `session_answers`
- Produces: Routes `/admin/login`, `/admin/dashboard`, `/admin/users`, `/admin/display` (route guard redirecting unauthenticated users to `/admin/login`)

- [ ] **Step 1: Implement `AdminLoginView.vue` and `AdminLayout.vue`**

Sidebar with 3 groups: `แดชบอร์ด` (`ภาพรวมแดชบอร์ด`), `ข้อมูลผู้ใช้` (`ภาพรวมข้อมูลผู้ใช้`, `บอร์ดนักสืบหน้าใหม่ Display`), `เนื้อหาเกม` (`จัดการเนื้อหาเคส`, `จัดการเนื้อหาเช็คลิสต์`, `ตั้งค่าโพยนักสืบกลาง`). Top-right shows logged-in admin email.

- [ ] **Step 2: Implement `DashboardView.vue`**

Quick date filters (`วันนี้`, `7 วันล่าสุด`, `30 วันล่าสุด`, custom range), 4 KPI cards, Chart.js daily player bar chart, sortable `อัตราตอบถูกต่อเคส` table linking to Case Detail.

- [ ] **Step 3: Implement `UsersView.vue` and `DisplayControlView.vue`**

`UsersView`: search, department/time filters, sort, pagination, `User Detail Modal` showing 3 summary values + 5 cases from `case_snapshot`, soft-delete (`ลบ`) removing from both TV and Dashboard. `DisplayControlView`: 4 department filter tabs, search, visibility filter, eye icon toggling `is_visible_on_tv` immediately (keeps Dashboard stats), and `ลบ`.

- [ ] **Step 4: Build check**

Run: `npm run build`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add src/views/admin/ && git commit -m "feat: add Back Office auth, dashboard, users history, and TV moderation"
```

---

### Task 8: Back Office Content CRUD (Multi-Income Cases, Checklist, Global Settings)

**Files:**
- Create: `src/views/admin/CasesView.vue`
- Create: `src/views/admin/CaseDetailView.vue`
- Create: `src/views/admin/CaseFormView.vue`
- Create: `src/views/admin/ChecklistsView.vue`
- Create: `src/views/admin/SettingsView.vue`

**Interfaces:**
- Consumes: `calculateCaseTax()`, Supabase Storage, `admin_soft_delete_case()`, `cases`, `case_income_sources`, `evidences`, `checklist_groups`, `checklist_items`, `game_settings`
- Produces: Routes `/admin/cases`, `/admin/cases/:id`, `/admin/cases/new`, `/admin/cases/:id/edit`, `/admin/checklists`, `/admin/settings`

- [ ] **Step 1: Implement `CasesView.vue` and `CaseDetailView.vue`**

Pool summary bar (`X/15 เคส | รายได้หลายประเภท: Y | เสียภาษี: A | ไม่ต้องเสียภาษี: B`), filters (search, checklist group, single/multi-income, taxable/non-taxable), table showing `รายได้รวม / เงินได้สุทธิ`, `เสียภาษี / ไม่ต้องเสียภาษี`, soft delete calling `admin_soft_delete_case` with clear error toast on guardrail block. Detail view shows read-only 3 boxes + link to `ตั้งค่าโพยนักสืบกลาง`.

- [ ] **Step 2: Implement `CaseFormView.vue`**

3-section form: (1) Client info + image upload + checklist group dropdown; (2) Question (single source of truth), `tax_form`, dynamic `case_income_sources` rows (`+ เพิ่มแหล่งรายได้`, auto-linking `40(1)`/`40(2)` to `40_1_2` shared cap), live read-only preview via `calculateCaseTax()`, `tax_explanation`, `filing_reason`; (3) Evidence 1 (read-only calculated total expense + text/image), Evidence 2 (personal allowance amount + text/image), Evidence 3 (toggle มี/ไม่มี + amount + text/image).

- [ ] **Step 3: Implement `ChecklistsView.vue` and `SettingsView.vue`**

`ChecklistsView`: `+ เพิ่มกลุ่มสายอาชีพใหม่` modal, accordion inline editing for steps 1–3 enforcing max `7` sub-items total. `SettingsView`: edit global `โพยนักสืบ`, upload stepped tax-rate table image, edit NIT 2570 default copy, reference copy, and `tax_threshold` (`150000`).

- [ ] **Step 4: Build & unit tests check**

Run: `npx vitest run && npm run build`
Expected: All tests PASS and production build succeeds.

- [ ] **Step 5: Commit**

```bash
git add src/views/admin/ && git commit -m "feat: add multi-income case CRUD, checklist editor, and global settings"
```

---

### Task 9: Final Integration, Router Wiring & Deployment Readiness

**Files:**
- Modify: `src/router/index.ts`, `src/App.vue`
- Create: `.env.example`, `README.md`

- [ ] **Step 1: Wire all routes & mobile-first responsive polish**

Connect `/`, `/play`, `/summary`, `/display`, and `/admin/*` with proper auth guard. Confirm `html` meta viewport prevents unintended zoom on iOS Safari / Android Chrome / LINE in-app browser.

- [ ] **Step 2: Run full test suite & production build**

Run: `npx vitest run && npm run build`
Expected: PASS with zero errors.

- [ ] **Step 3: Commit**

```bash
git add -A && git commit -m "chore: wire routes, env example, and README for deployment"
```

---

## Self-Review Check

- **Spec coverage:** 8 DB tables (Task 2), `start_game` 1 multi-income + 4 single-income + mixed taxable/non-taxable from 15 cases (Task 2), global `โพยนักสืบ` (`game_settings`, Tasks 2/3/8), Tutorial 4 steps with Step 2 spotlight & Step 4 `≤ 40%` fixes (Task 3), Main Game red flag bar & optional 3 cards (Task 4), Unified Review Template Mode A & B + Checklist Back/Home + PNG export/share (Task 5), Display Board TV + queue + moderation sync (Task 6), Back Office Auth/Dashboard/Users/Display Control/Case CRUD/Checklist/Settings (Tasks 7–8), Deployment wiring (Task 9).
- **No placeholders / consistent names:** Exact signatures (`calculateCaseTax`, `mapAmountToBarPercent`, `getDepartment`, `start_game`, `submit_answer`, `report_in`, `admin_soft_delete_case`, `get_dashboard_stats`, `get_display_board`) match across tasks.
- **Review Focus tests:** All 5 high-risk scenarios are explicitly pinned to Tasks 1, 2, 4, 6, 7, and 8.
