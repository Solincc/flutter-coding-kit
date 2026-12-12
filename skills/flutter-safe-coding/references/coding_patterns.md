# Flutter Safe Coding Patterns (Good vs Bad)

Concrete Dart examples following Anthropic's skill authoring practice: show what to do and what to avoid.

## 1. Root-Cause Lifecycle vs Patch-on-Patch

**Bad (patch-on-patch inside a growing widget):**
```dart
bool _isLoading = false;
Future<void> _load() async {
  _isLoading = true;
  final data = await api.fetch(); // No cancel, no generation, no user binding
  if (!mounted) return;
  _items = data;
  setState(() {}); // Blind full-subtree refresh
}
```

**Good (generation + session guard + cancellation):**
```dart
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
    // Emit immutable state...
  }
}
```

## 2. Integer-Cent Money vs Floating-Point Arithmetic

**Bad:**
```dart
final yuan = double.tryParse(raw) ?? 0;
if (yuan < 100 || yuan > 50000) return null;
final cents = (yuan * 100).toInt(); // Floating-point truncation risk (e.g. 19.99 * 100 = 1998.9999...)
```

**Good:**
```dart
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

## 3. Payment Submit & Third-Party Recovery

Key invariants before/after `await`:
1. Wrap the page in `PopScope(canPop: !_submitting)` while order creation or native pay SDK is in flight.
2. Re-check `ModalRoute.of(context)?.isCurrent == true` after async order creation before launching the native pay SDK.
3. Re-check `currentUserId == sessionUserId` after confirmation dialogs before calling the submit API.
4. Wrap external pay SDKs with a `WidgetsBindingObserver` lifecycle guard that resolves with `cancelled`/`unknown` if `AppLifecycleState.resumed` fires without a native SDK callback, and dispose it in `finally`.
5. On `cancelled`/`unknown` (e.g. Alipay `8000`/`6004`), poll the server order-status endpoint by order number and verify `amountCents` before showing success.

## 4. Account-Scoped Storage & Cache Envelopes

**Bad:**
```dart
// Plain SharedPreferences for token, no user prefix, no version/TTL
prefs.setString('auth_token', token);
prefs.setString('cached_profile', jsonEncode(profile));
```

**Good:**
- Store auth tokens in encrypted `SecureStorage`.
- Prefix disk/cache keys with `userId` (or wipe the user directory on logout/switch).
- Include `schemaVersion` and `updatedAt` in cached JSON envelopes; treat corrupt or expired cache entries as a cache miss rather than crashing.

## 5. Behavior-First Tests (Out-of-Order & Account Switch)

Test observable behavior rather than private fields:
- Simulate `refresh()` completing *before* an older `loadMore()` / `initState()` future resolves, and assert the stale response does not overwrite newer state.
- Simulate `currentUserId` changing while an async fetch is in flight, and assert the old user's response is discarded.
