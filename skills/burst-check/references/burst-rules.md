# Burst Compatibility Rules — Detailed Reference

## Rule Details

### BURST-001: Bool Usage
**Regex**: `\bbool\b` (word boundary match)
**Context**: Inside `struct` bodies that implement `IComponentData`, `ISystem`, `IJobEntity`, `IJobChunk`, `ICleanupComponentData`, `IBufferElementData`, or have `[BurstCompile]`
**Exclude**:
- Files under `Editor/` folders
- Classes inheriting `MonoBehaviour`, `ScriptableObject`, `EditorWindow`
- Lines starting with `//` or inside `/* */` blocks
- Lines inside string literals
**Fix**: Replace `bool` with `byte`. Use `0` for false, `1` for true. Consider helper property: `public bool IsAlive => _isAlive != 0;` (only in non-Burst contexts).
**Unity Docs**: https://docs.unity3d.com/Packages/com.unity.burst@1.8/manual/csharp-burst-intrinsics-type-discovery.html

### BURST-002: String Usage
**Regex**: `\bstring\b` as field type or method parameter
**Context**: Same as BURST-001
**Exclude**:
- `using` statements
- XML doc comments (`/// <summary>`)
- `FixedString` variants (FixedString32Bytes, FixedString64Bytes, etc.)
- `[MenuItem("...")]` and other attribute string literals
- `Debug.Log` calls (not Burst-compiled)
**Fix**: Use `FixedString32Bytes` (32B), `FixedString64Bytes` (64B), `FixedString128Bytes` (128B), `FixedString512Bytes` (512B), `FixedString4096Bytes` (4096B).

### BURST-003: Class in DOTS
**Regex**: `\bclass\s+\w+\s*.*:\s*.*(ISystem|IJobEntity|IJobChunk|IComponentData|ICleanupComponentData|IBufferElementData|IAspect)`
**Context**: Any `.cs` file
**Exclude**: None — this is always an error
**Fix**: Change `class` to `struct`. Ensure all fields are unmanaged/blittable.

### BURST-004: Managed Collections
**Regex**: `\b(List|Dictionary|HashSet|Queue|Stack|LinkedList|SortedList|SortedDictionary|SortedSet)<`
**Context**: Inside DOTS structs or Burst-compiled methods
**Exclude**:
- `using System.Collections.Generic;` (import statement)
- `NativeList`, `NativeHashMap`, `NativeHashSet`, `NativeQueue` (already correct)
- `FixedList` variants (already correct)
**Fix mapping**:
- `List<T>` → `NativeList<T>` (heap) or `FixedList32Bytes<T>` (stack, small)
- `Dictionary<K,V>` → `NativeHashMap<K,V>` or `NativeParallelHashMap<K,V>`
- `HashSet<T>` → `NativeHashSet<T>` or `NativeParallelHashSet<T>`
- `Queue<T>` → `NativeQueue<T>`

### BURST-005: Virtual/Abstract/Override
**Regex**: `\b(virtual|abstract|override)\b`
**Context**: Inside structs with `[BurstCompile]` or implementing DOTS interfaces
**Exclude**:
- Classes (vtable dispatch is fine in managed code)
- Interface implementation keyword `override` on `OnCreate/OnUpdate/OnDestroy` in ISystem — these are actually valid (Burst uses source generation, not vtable). **This is a known false positive — suppress for ISystem lifecycle methods.**
**Fix**: Use direct method calls. For polymorphism, use function pointers (`FunctionPointer<T>`) or strategy pattern with generic type parameters.

### BURST-006: DynamicBuffer (Configurable)
**Regex**: `DynamicBuffer<`
**Context**: Any DOTS code
**Exclude**: None by default
**Configurable**: Set `BURST006_ENABLED=false` in your project's CLAUDE.md to disable this rule if your project uses DynamicBuffer legitimately.
**Fix**: Use fixed-size component arrays, split into multiple components, or use a per-entity mask approach.

### BURST-007: Component Size > 128 Bytes
**Estimation method**:
- `float4` / `int4` / `uint4` = 16 bytes
- `float3` / `int3` = 12 bytes
- `float2` / `int2` = 8 bytes
- `float` / `int` / `uint` / `Entity` = 4 bytes
- `half` / `short` / `ushort` = 2 bytes
- `byte` / `sbyte` = 1 byte
- `double` / `long` / `ulong` = 8 bytes
- `FixedString32Bytes` = 32 bytes
- `FixedString64Bytes` = 64 bytes
- Nested struct: sum of its fields + alignment padding
**Threshold**: 128 bytes (configurable)
**Fix**: Split into multiple components. Related data stays together.

### BURST-008: .Complete() in Hot Path
**Regex**: `\.Complete\(\)`
**Context**: Systems in performance-critical groups
**Hot-path groups** (configurable): SpatialHashGroup, SensoryGroup, BrainGroup, LocomotionGroup, VitalsGroup
**Exclude**:
- `OnCreate()`, `OnStartRunning()`, `OnDestroy()`, `OnStopRunning()` — initialization/cleanup is OK
- Systems explicitly marked as non-hot-path
- Comment: `// COMPLETE_OK` on the same line (manual suppression)
**Fix**: Chain `state.Dependency` through the job schedule call. Only `.Complete()` at ECB sync boundaries.

### BURST-009: Boxing
**Regex**: `\bobject\b` as parameter/field type, `\.ToString\(\)`, `\.GetType\(\)`, `\.GetHashCode\(\)` (inherited from System.Object)
**Context**: Inside `[BurstCompile]` methods/structs
**Exclude**:
- `ToString()` calls in non-Burst MonoBehaviour code
- `override string ToString()` declarations (these won't be called from Burst)
**Fix**: Avoid `object` type entirely. Use generic parameters `<T>` with `where T : unmanaged`. Replace `ToString()` with `FixedString` formatting.

### BURST-010: Exception Handling
**Regex**: `\b(try|catch|finally)\b`
**Context**: Inside `[BurstCompile]` methods
**Exclude**:
- Non-Burst methods in the same file
- Code guarded by `#if !UNITY_BURST_EXPERIMENTAL_TRAP`
**Fix**: Return error codes or use `Unity.Burst.CompilerServices.Hint.Unlikely()` for error paths. Use `[Conditional("ENABLE_UNITY_COLLECTIONS_CHECKS")]` for debug-only validation.

## Severity Levels

- **ERROR**: Will cause Burst compilation failure. Must fix before shipping.
- **WARN**: Performance concern or project convention violation. Should fix but won't break compilation.

## Suppression

Add `// burst-check:ignore` on any line to suppress all rules for that line.
Add `// burst-check:ignore BURST-XXX` to suppress a specific rule.
