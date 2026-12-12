# Flutter Safe Coding Patterns

Concrete Dart implementation patterns corresponding to `SKILL.md`.

## 1. Generation + Session Guarded Controller (Weak Network & Account Switch)

```dart
class SampleState {
  const SampleState({this.items = const [], this.isLoading = false});
  final List<String> items;
  final bool isLoading;
}

// Watch currentUserIdProvider in build() so account switches auto-reset.
// Use generation + boundUserId to discard stale responses.
class SampleController {
  int _generation = 0;
  String _boundUserId = '';

  bool _isCurrent(int gen, String userId, bool mounted) =>
      mounted && _generation == gen && _boundUserId == userId;

  Future<void> refresh(String currentUserId, Future<List<String>> Function() fetch) async {
    if (currentUserId.isEmpty) return;
    final gen = ++_generation;
    _boundUserId = currentUserId;
    final data = await fetch();
    if (!_isCurrent(gen, currentUserId, true)) return; // Discard stale/cross-account response
    // Apply data...
  }
}
```

## 2. Integer-Cent Money & Safe Submit Guard (Payment & Double-Submit)

```dart
// Parse & validate in integer cents, never double arithmetic.
int? parseValidCents(String raw, {required int minCents, required int maxCents}) {
  final trimmed = raw.trim();
  if (!RegExp(r'^\d+(?:\.\d{1,2})?$').hasMatch(trimmed)) return null;
  final parts = trimmed.split('.');
  final yuan = int.tryParse(parts[0]);
  if (yuan == null) return null;
  final fen = parts.length == 2 ? int.parse(parts[1].padRight(2, '0')) : 0;
  final cents = yuan * 100 + fen;
  if (cents < minCents || cents > maxCents) return null;
  return cents;
}
```

Key submit invariants:
1. Wrap the page with `PopScope(canPop: !_submitting)` while order creation or native SDK payment is in flight.
2. Re-check `ModalRoute.of(context)?.isCurrent == true` after async order creation before launching the native pay SDK.
3. Re-check `currentUserId == sessionUserId` after confirmation dialogs before calling the submit API.
4. On unknown/cancelled third-party SDK results, poll the server order-status endpoint by order number and verify `amountCents` before showing success.

## 3. Third-Party Payment Lifecycle Guard (No-Callback Recovery)

When launching an external payment app (WeChat/Alipay), register a `WidgetsBindingObserver` that resolves with `cancelled`/`unknown` if `AppLifecycleState.resumed` fires without a native SDK callback (after a short grace window for platform channel delivery). Always dispose the observer in `finally` so the UI never deadlocks in `_submitting = true`.

## 4. Account-Scoped Storage & Cache Keys

- Prefix disk/cache keys with `userId` (or clear the user directory on logout/switch).
- Store auth tokens in encrypted `SecureStorage`, never `SharedPreferences`.
- Include a `schemaVersion` and `updatedAt` timestamp in cached JSON envelopes; treat corrupt or expired cache entries as a cache miss rather than crashing.
