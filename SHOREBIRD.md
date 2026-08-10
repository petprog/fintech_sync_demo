# Shorebird — Over-the-Air Dart Code Patching

## What is Shorebird?

Shorebird enables **over-the-air (OTA) updates for Flutter apps** — similar to CodePush for React Native. It patches the **Dart code** in your release binary without requiring a full App Store / Play Store review cycle.

## What Shorebird CAN Patch

| Patchable | Example in this app |
|-----------|-------------------|
| Dart business logic | Fixing the conflict-resolution merge logic in `resolve_conflict_usecase.dart` |
| Dart UI code | Changing the color of the sync status chip from amber to orange |
| Bloc/Cubit state logic | Adjusting retry count from 5 to 3 in `sync_engine.dart` |
| String literals | Fixing a typo in a hardcoded error message |
| Algorithmic changes | Switching the default conflict strategy from LWW to field-level merge |

## What Shorebird CANNOT Patch

| NOT Patchable | Why |
|---------------|-----|
| Native code (Swift / Kotlin) | Shorebird patches the Dart VM snapshot, not native binaries. Our `CertPinning.swift` and `CertPinning.kt` require a store update. |
| Assets (images, fonts, JSON) | Assets are bundled in the native APK/IPA, outside the Dart snapshot. |
| `AndroidManifest.xml` | Manifest changes (permissions, intent-filters, deep links) require a store update. |
| `Info.plist` | Same as AndroidManifest — it's a native config file. |
| `pubspec.yaml` changes | Adding/removing dependencies requires a full rebuild. |
| Dart FFI bindings | FFI calls into native libraries are outside the Dart snapshot. |
| Platform channel method names | The native side must match — changing a channel name requires both sides to update. |

## Worked Example: Patching Conflict Resolution Post-Release

### Scenario
You released v1.0.0 with a bug in `resolve_conflict_usecase.dart`: the field-level merge strategy incorrectly treats `category` as a "dangerous" field (requiring manual resolution) when it should be a "safe" field (auto-mergeable).

### Bug Impact
Users see unnecessary conflict resolution dialogs when only the category changed — annoying but not data-corrupting.

### Traditional Fix Path (Store Update)
1. Fix the bug in `resolve_conflict_usecase.dart`
2. Bump version to 1.0.1
3. Build new APK/IPA
4. Submit to Play Store / App Store
5. Wait 1-3 days for review
6. Users update (some never do)

**Total time to fix: 2-5 days**

### Shorebird Fix Path (OTA Patch)
1. Fix the bug in `resolve_conflict_usecase.dart`:

```dart
// Before (bug): category is in _dangerousFields
static const Set<String> _dangerousFields = {'amount', 'status', 'category'};

// After (fix): category is in _safeFields
static const Set<String> _safeFields = {'note', 'tags', 'category'};
static const Set<String> _dangerousFields = {'amount', 'status'};
```

2. Create a Shorebird patch:

```bash
shorebird patch android --release-version 1.0.0+1
shorebird patch ios --release-version 1.0.0+1
```

3. Shorebird compiles the fixed Dart code into a patch diff.
4. On next app launch, the Shorebird updater downloads the ~50KB patch.
5. The app applies the patch and restarts with the fixed logic.

**Total time to fix: ~15 minutes**

### Why This Works
- The fix is pure Dart code (no native changes).
- No assets changed.
- No manifest changes.
- The method signature and platform channel contracts are unchanged.

### Why Shorebird Would NOT Work Here
If the bug was in `CertPinning.swift` (e.g., wrong SPKI hash), Shorebird can't patch it because it's native code. You'd need a full store update.

## Shorebird Limitations to Know for Interviews

1. **First launch**: The very first install always runs the store binary. The patch downloads in the background and applies on the next launch.

2. **Rollback**: Shorebird supports rollback to the previous patch, but NOT to the original store binary (without an uninstall/reinstall).

3. **Versioning**: Patches are tied to a specific release version. You can't patch v1.0.0 with code from v2.0.0 — the Dart snapshot structure must match.

4. **App Store compliance**: Apple's guidelines allow OTA code updates as long as the "primary purpose" of the app doesn't change. Shorebird is designed to stay within these bounds. Google Play has similar policies.

5. **Size**: Patches are typically 50-500KB (just the diff), vs 20-50MB for a full app update.
