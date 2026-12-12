---
name: flutter-safe-coding
description: Proactive engineering workflow and safety rules for writing Flutter/Dart production code. Distilled from Anthropic Claude Code best practices (Explore-Plan-Code-Verify) and @poteto's pstack engineering principles (root-cause first, verifiable units, deslop, prove it works), covering third-party SDKs, runtime/config, security, payments, weak network, offline recovery, cache/storage, and account switching.
---

# Flutter Safe Coding

Follow this **4-step engineering loop** before and during any Flutter/Dart implementation.
If `~/.config/flr-projects/<repo-name>/coding_rules.md` (or `extra_rules.md`) exists, read and apply it alongside this skill for project-specific conventions.

## Workflow: Explore → Plan → Code → Verify (No-Slop Loop)

1. **Explore First (Root Cause Over Guessing)**
   - Never edit on assumptions. Trace the actual call chain, state owner, and lifecycle *before* writing code.
   - For bugs: reproduce or prove the root cause from code/logs first; discard disproven hypotheses.
   - Before adding `if (!mounted) return`, `bool _isLoading`, or `_generation++`, decide **who owns and cancels** the async task (`CancelToken`, `ref.onDispose`, `StreamSubscription.cancel`).
2. **Plan Verifiable Units (Blast Radius)**
   - Break work into small, independently verifiable units. Map module boundaries, affected callers, and failure/offline/account-switch paths before crossing layers.
   - Never add a new `pubspec.yaml` dependency without explicit approval.
3. **Code with Discipline (10 Core Guardrails)**
   - Follow the domain rules below; prefer minimal, root-cause changes over defensive patches.
4. **Deslop & Prove It Works**
   - **Deslop pass**: Review your own diff before finishing — strip redundant comments, speculative abstractions, unused helpers, empty `setState(() {})`, and dead flags.
   - **Prove it works**: Never claim done from syntax or "looks right". Test **external behavior** (not internal mocks), cover out-of-order/offline/account-switch paths, and run deterministic checks (`dart analyze` / `flutter test`).

---

## Core Engineering Guardrails

### 1. Third-Party Libraries & Native SDKs
- **Anti-Corruption Layer (ACL)**: Never call third-party SDKs (RTC, IM, Map, Push, Pay, WebView) or raw `MethodChannel` directly from UI/Widgets. Wrap them behind Domain interfaces + Data/Service executors.
- **Resource & lease ownership**: Native players, cameras, surfaces, and controllers must hold explicit `acquire`/`release` or lease/generation tokens so a closing old page never stops a newly opened page's active surface.

### 2. Runtime & Configuration Environment
- **Strict config isolation**: Read secrets, API hosts, and feature flags from `.env` / `--dart-define` / build flavors — never hardcode keys, tokens, or environment URLs in Dart code.
- **Safe debug/sandbox defaults**: Debug/sandbox flags (e.g., payment sandbox, mock switches, dev menus) must default to `false`, require explicit debug/dev guards, and never persist into production user config.
- **Cross-platform parity**: Never assume a single OS. Handle Android/iOS/Web/Desktop differences (safe areas, `PopScope`, keyboard insets, lifecycle resume, permissions) via explicit platform abstractions.

### 3. Security & Privacy
- **Zero secret or PII leaks**: Never commit `.env*`, keystores, or credentials; never use `print()` or log tokens, auth headers, passwords, or raw payment order strings.
- **Boundary validation**: Validate deep links, route `extra`/`queryParameters`, and external inputs with explicit types and auth/permission guards before acting.
- **64-bit IDs & Raw Maps**: Keep large/64-bit IDs as `String`. Convert raw `Map<String, dynamic>` into typed DTOs/Entities at the Data boundary; never pass raw `Map` into Domain or UI.
- **Token refresh state machine**: Centralize 401/auth-expired refresh behind a single-flight concurrency lock; never trigger logout endpoints blindly or allow infinite refresh loops.

### 4. Payment & Financial Precision
- **Integer cents only**: Perform all client-side money calculations, comparisons, and input validations in integer cents (`int`), never `double` arithmetic.
- **Never trust client payment status**: Never mark an order paid or compute balances locally. Always verify via server order-status endpoints and confirm order amount matches.
- **Unknown & no-callback recovery**: Wrap external pay SDK calls with an app-lifecycle guard so returning without a callback releases the lock. Treat unknown/pending SDK codes (e.g., Alipay `8000`/`6004`) as "poll order status", never as "failed — pay again".
- **Double-submit & mid-flight exit**: Lock submit state (`_submitting`), guard back navigation with `PopScope(canPop: !_submitting)` during order creation/SDK launch, and re-check active `userId` after confirmation dialogs.
- **Null vs Zero**: Keep missing backend amounts as `null` and render `--` (unless a spec explicitly mandates `0.00`).

### 5. Weak Network, Tap Guards & Concurrency
- **Prevent double-push & double-submit**: Guard navigation pushes and async action buttons against rapid multi-taps on slow networks.
- **Control automatic retries**: Explicitly disable framework exponential-backoff retries (e.g., Riverpod 3 `retry: noRetry`) on business/payment/list providers where silent retries would hammer the backend.
- **No N+1 in UI**: Never fire per-item remote fetches inside `build()`, `itemBuilder()`, cards, or avatars. Fetch batched typed data in the page/session controller and pass it down.
- **Bound async callbacks**: Capture `generation` and `userId` before `await`; discard stale results on return.

### 6. Offline & Network Recovery
- **Degrade by criticality**: Separate primary data errors from secondary panel errors (e.g., balance loads even if history fails, with inline retry). Never cache transient error states as valid empty data.
- **Idempotent recovery**: On `AppLifecycleState.resumed` or reconnect, trigger generation-guarded refreshes instead of blind parallel reloads racing with pagination.
- **Clean cancellation**: Cancel `CancelToken`s, `Timer`s, and `StreamSubscription`s in `dispose()` / `ref.onDispose()`.

### 7. Caching & Local Storage
- **Classify storage by sensitivity**: Auth tokens/keys → encrypted `SecureStorage` (never `SharedPreferences`); structured data → Repository-wrapped local DB (never direct DAO in UI/Providers); non-sensitive prefs → `SharedPreferences`.
- **Bound & version caches**: Attach `schemaVersion`, TTL, and size limits to caches so corrupt or expired entries fail safely as a cache miss.

### 8. Account Switching & Session Isolation
- **Bind state to user session**: Every user-scoped provider/controller must watch the active `userId` provider so account switches automatically rebuild or reset state.
- **Atomic cleanup on logout/switch**: Clear in-memory caches, pagination cursors, drafts, push/IM bindings, and user-scoped storage directories on account switch.
- **Verify session before commit/display**: Assert `boundUserId == currentUserId` before applying async responses or submitting forms after dialogs.

### 9. UI, L10n & Verification
- **Project UIKit & L10n**: Reuse project design tokens, UIKit components, and localization (`l10n`) — no hardcoded colors, raw asset paths, or hardcoded UI text.
- **Concrete examples**: See `references/coding_patterns.md` for Good vs Bad Dart patterns.
