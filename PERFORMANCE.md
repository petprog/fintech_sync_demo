# Performance Profiling & Optimization

This document describes the before/after performance optimizations implemented in this app, with instructions for reproducing the measurements in Flutter DevTools.

## How to Reproduce

### 1. Open Flutter DevTools

```bash
flutter run --profile  # Must be profile mode, NOT debug
# Then open the DevTools URL printed in the console
```

### 2. Navigate to the Performance Tab

In DevTools, select the **Performance** tab to see the timeline.

### 3. Toggle the Optimization Flag

On the Transactions page, tap the **speed icon** in the app bar to toggle between optimized and unoptimized rendering.

## Optimization 1: BlocSelector vs Full BlocBuilder

### Before (Unoptimized)
- Uses `BlocBuilder<TransactionsBloc, TransactionsState>` with no selector.
- **Every** property change on `TransactionsState` (including `isLoading`, `errorMessage`, `lastCursor`) triggers a full rebuild of the entire transaction list.
- Visible in DevTools: the build phase includes the entire scaffold, not just the list.

### After (Optimized)
- Uses `BlocSelector` to select only `state.transactions`.
- Rebuilds only when the transaction list itself changes.
- Other state changes (loading indicator, cursor) don't trigger list rebuilds.

### Expected DevTools Difference
- **Before**: ~2-5ms build time per state change (rebuilds ~120 widgets).
- **After**: ~0.5-1ms build time (rebuilds only changed rows).

## Optimization 2: RepaintBoundary per Row

### Before (Unoptimized)
- No `RepaintBoundary` around list rows.
- When one row's sync status changes, the **entire visible list** repaints.

### After (Optimized)
- Each `TransactionRow` is wrapped in `RepaintBoundary`.
- When one row's sync status chip animates, only **that row** repaints.

### How to See This
1. Open DevTools → **Rendering** tab.
2. Enable "Show Repaint Rainbow" (each repaint changes the overlay color).
3. Trigger a sync on a single transaction.
4. **Before**: All visible rows flash (same color change).
5. **After**: Only the syncing row flashes.

## Optimization 3: Isolate vs Main Thread Computation

### Toggle
Settings → Developer → "Use Isolate for Compute"

### Before (Main Thread)
- JSON parsing and balance computation run on the main isolate.
- For 120+ transactions, the main thread blocks for ~10-30ms.
- Visible as a jank spike in the DevTools timeline.

### After (Background Isolate)
- Same computation runs via `compute()` on a separate isolate.
- Main thread stays responsive (no jank).
- Small overhead (~2-5ms) from isolate spawn and data serialization.

### When to Use Which
| Dataset Size | Best Approach |
|-------------|---------------|
| < 50 items | Main thread (isolate overhead exceeds benefit) |
| 50-500 items | Background isolate (clear benefit) |
| 500+ items | Background isolate + chunked processing |

## Optimization 4: Cursor-Based Pagination

### Why Not Offset Pagination?
Offset pagination (`LIMIT 30 OFFSET 60`) suffers from "page drift":
- If a new item is inserted while the user is on page 3, all subsequent pages shift by one.
- Result: users see duplicate items or skip items entirely.

### Cursor Pagination
- The cursor is the last item's ID (stable identifier).
- New inserts don't affect existing pages.
- The query uses `WHERE createdAt < cursor_item.createdAt` for consistent ordering.

## DevTools Timeline Screenshots

> **TODO**: Take screenshots during a screen-share session showing:
> 1. Timeline with unoptimized rendering (wide build bars)
> 2. Timeline with optimized rendering (narrow build bars)
> 3. Repaint Rainbow showing isolated vs full-list repaints
> 4. Isolate timeline showing main-thread jank vs smooth background computation

These screenshots become interview artifacts — "Here's the actual DevTools output showing the difference my optimization made."

## Performance Overlay

Toggle in Settings → Developer → "Performance Overlay"

The overlay shows two graphs:
- **Top (GPU)**: Time to rasterize (render) each frame.
- **Bottom (UI)**: Time to build (lay out) each frame.

A green bar means the frame rendered within 16ms (60fps). A red bar means jank — the frame took too long and was dropped.

### Reading Jank Spikes
1. **Frequent UI jank**: Too many widget rebuilds. Check BlocBuilder scope.
2. **Frequent GPU jank**: Too many layers or complex paint operations. Check for unnecessary opacity/clip operations.
3. **Occasional spikes**: Usually GC pauses or first-frame shader compilation ("shader jank"). Mitigated by Impeller (iOS) or `--enable-impeller` (Android).
