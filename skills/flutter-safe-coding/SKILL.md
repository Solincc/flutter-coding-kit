---
name: flutter-safe-coding
description: Proactive engineering and safety rules for writing Flutter/Dart production code. Use BEFORE designing or modifying features, async state, networking, payments, caching/storage, environment config, third-party SDKs, or account-switching flows to prevent root-cause bugs and patch-on-patch code.
---

# Flutter Safe Coding

Follow these engineering rules **before** writing or modifying Flutter/Dart code. Prefer fixing root causes over layering defensive patches.

If `~/.config/flr-projects/<repo-name>/coding_rules.md` (or `extra_rules.md`) exists, read and apply it alongside this skill for project-specific conventions.

## 0. Root-Cause First (Anti-Patching)

- **Own the lifecycle**: Before adding `if (!mounted) return`, `bool _isLoading`, or `_generation++`, decide **who owns and cancels** the async task (`CancelToken`, `ref.onDispose`, `StreamSubscription.cancel`).
- **No blind state-refresh patches**: Never use empty `setState(() {})` to force subtree rebuilds; drive UI from immutable state.
- **No growing god-widgets**: If a stateful widget or controller exceeds ~800 lines or already has tangled flags/epochs, extract a focused state machine/coordinator instead of adding another local flag.
- **Verify project overrides**: Check local project rules and `pubspec.yaml` before introducing patterns or helpers.

## 1. Third-Party Libraries & Native SDKs

- **No unapproved dependencies**: Never add a new package to `pubspec.yaml` without explicit user approval.
- **Anti-Corruption Layer (ACL)**: Never call third-party SDKs (RTC, IM, Map, Push, Pay, WebView) or raw `MethodChannel` directly from UI/Widgets. Wrap them behind Domain interfaces + Data/Service executors.
- **Resource & lease ownership**: Native players, cameras, surfaces, and controllers must have explicit `acquire`/`release` or generation/lease tokens so a closing old page never stops or corrupts a newly opened page's active surface.

## 2. Runtime & Configuration Environment

- **Strict config isolation**: Read secrets, API hosts, and feature flags from `.env` / `--dart-define` / build flavors — never hardcode keys, tokens, or environment URLs in Dart code.
- **Safe debug/sandbox defaults**: Debug/sandbox flags (e.g., payment sandbox, mock switches, dev menus) must default to `false`, require explicit debug/dev guards, and never persist into production user config.
- **Cross-platform parity**: Never assume a single OS. Handle Android vs iOS differences (safe areas, back navigation/`PopScope`, keyboard insets, lifecycle resume, permission models, desktop/web constraints) via explicit platform abstractions.

## 3. Security & Privacy

- **Zero secret or PII leaks**: Never commit `.env*`, keystores, or credentials; never use `print()` or log full tokens, auth headers, passwords, or raw payment order strings.
- **Boundary validation**: Validate deep links, route `extra`/`queryParameters`, and external inputs with explicit types and auth/permission guards before acting.
- **64-bit IDs & Raw Maps**: Keep large/64-bit IDs as `String` (never `int`/`double` in JSON across web/native boundaries). Convert raw `Map<String, dynamic>` into typed DTOs/Entities at the Data boundary; never pass raw `Map` into Domain or UI.
- **Token refresh state machine**: Centralize 401 / auth-expired refresh behind a single-flight concurrency lock; never trigger logout endpoints blindly or allow infinite refresh loops.

## 4. Payment & Financial Precision

- **Integer cents only**: Perform all client-side money calculations, comparisons, and input validations in integer cents (`int`), never `double` arithmetic.
- **Never trust client payment status**: Never mark an order paid or compute balances locally. Always verify via server order-status/receipt endpoints and confirm order amount matches.
- **Handle unknown & no-callback states**: Wrap third-party pay SDK calls with an app-lifecycle guard so returning from an external pay app without a callback releases the in-flight lock. Treat unknown/pending SDK codes (e.g., Alipay `8000`/`6004`) as "query order status", never as "failed — pay again".
- **Prevent double-submit & mid-flight exit**: Lock submit state (`_submitting`), guard back navigation with `PopScope(canPop: !_submitting)` during order creation/SDK launch, and re-check active user session after confirmation dialogs.
- **Null vs Zero display**: Keep missing backend amounts/commissions as `null` and render `--` (unless a spec explicitly mandates `0.00`). Never silently turn missing data into `0`.

## 5. Weak Network, Tap Guards & Concurrency

- **Prevent double-push & double-submit**: Guard navigation pushes and async action buttons against rapid multi-taps on slow networks.
- **Control automatic retries**: Explicitly disable framework exponential-backoff retries (e.g., Riverpod 3 `retry: noRetry`) on business/payment/list providers where silent retries would hammer the backend.
- **No N+1 in UI**: Never fire per-item remote fetches inside `build()`, `itemBuilder()`, cards, or avatars. Fetch batched typed data in the page/session controller and pass it down.
- **Bound every async callback**: Capture `generation` and `userId` before `await`; discard stale results on return.

## 6. Offline & Network Recovery

- **Graceful degradation & explicit retry**: Separate critical primary data errors from secondary panel errors (e.g., balance loads even if history fails, with inline retry). Do not cache transient error states as valid empty data.
- **Lifecycle & connectivity recovery**: On `AppLifecycleState.resumed` or network reconnect, trigger idempotent generation-guarded refreshes instead of blind parallel reloads that race with in-flight pagination.
- **Clean cancellation**: Cancel in-flight `CancelToken`s, `Timer`s, and `StreamSubscription`s in `dispose()` / `ref.onDispose()`.

## 7. Caching & Local Storage

- **Classify storage by sensitivity**:
  - Auth tokens / keys → encrypted `SecureStorage` (never `SharedPreferences` or plain SQLite).
  - Structured offline data → Repository-wrapped local DB (never access DAO directly from UI/Providers).
  - Non-sensitive UI prefs → `SharedPreferences` / key-value store.
- **Bound & version caches**: Attach schema/version keys, TTL, and size limits to disk/memory caches so stale or incompatible payloads fail safely and evict cleanly.

## 8. Account Switching & Session Isolation

- **Bind state to user session**: Every user-scoped provider/controller must watch the active `userId` provider so account switches automatically rebuild or reset state.
- **Atomic cleanup on logout/switch**: Clear in-memory caches, pagination cursors, drafts, push/IM bindings, and user-scoped storage directories on account switch.
- **Verify session before commit/display**: Before applying async responses or submitting forms after dialogs, assert `boundUserId == currentUserId` so User A's data never leaks into User B's screen or request.

## 9. UI & Verification Discipline

- **Project UIKit & L10n**: Reuse project design tokens, UIKit components, and localization (`l10n`) — no hardcoded colors, raw asset paths, or hardcoded UI text. Neutralize default Material ripples/dividers where required by the design system.
- **Write out-of-order tests**: For every async controller, payment recovery, or account-switch flow, write unit/widget tests proving stale responses arriving after refresh or user switch are discarded.
- **Detail patterns**: See `references/coding_patterns.md` for concrete Dart templates.
