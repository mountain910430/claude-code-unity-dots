---
name: burst-check
description: Scan C# files for Burst-incompatible patterns in Unity DOTS code. Use when the user asks to "check Burst compatibility", "lint for Burst", "find Burst errors", "validate ISystem code", "validate IJobEntity code", mentions "BurstCompile issues", or asks about "bool in Burst", "string in ECS", or "managed types in DOTS". Also trigger when reviewing any new DOTS system or job code.
argument-hint: [file-or-directory-path]
allowed-tools: [Read, Glob, Grep, Bash]
---

# Burst Compatibility Checker

Scan C# source files for patterns that will fail Burst compilation or violate DOTS best practices.

## Arguments

Target path: $ARGUMENTS (defaults to `Assets/Scripts/**/*.cs` if empty)

## Rules

| ID | Pattern | Severity | Fix |
|----|---------|----------|-----|
| BURST-001 | `bool` field in IComponentData/ISystem/IJobEntity/IJobChunk | ERROR | Use `byte` (0/1) |
| BURST-002 | `string` in Burst-compiled context | ERROR | Use `FixedString32Bytes` / `FixedString64Bytes` |
| BURST-003 | `class` implementing DOTS interfaces | ERROR | Use `struct` |
| BURST-004 | `List<T>`, `Dictionary<>`, `HashSet<>` | ERROR | Use `NativeList`, `NativeHashMap`, `FixedList` |
| BURST-005 | `virtual`, `abstract`, `override` in Burst struct | ERROR | Remove polymorphism, use direct calls |
| BURST-006 | `DynamicBuffer<>` usage | WARN | Use fixed-size components (configurable — see references/burst-rules.md) |
| BURST-007 | IComponentData struct > 128 bytes | WARN | Split into multiple components |
| BURST-008 | `.Complete()` in hot-path systems | WARN | Chain `state.Dependency` instead |
| BURST-009 | Boxing: `object` param, `.ToString()` in Burst | ERROR | Avoid boxing, use FixedString |
| BURST-010 | `try`/`catch`/`finally` in Burst | ERROR | Return error codes |

## Workflow

1. **Scope files**: If `$ARGUMENTS` is provided, scope to that path. Otherwise scan `Assets/Scripts/**/*.cs`.

2. **Find DOTS files**: Use Grep to find files containing `[BurstCompile]`, `ISystem`, `IJobEntity`, `IJobChunk`, `IComponentData`, `ICleanupComponentData`, `IBufferElementData`, `IAspect`.

3. **For each matching file**: Read and check against each rule:
   - **BURST-001**: Grep for `\bbool\b` in struct bodies (exclude MonoBehaviour, Editor scripts, comments, strings)
   - **BURST-002**: Grep for `\bstring\b` as field/parameter type (exclude `using`, `summary`, comments, `FixedString`)
   - **BURST-003**: Grep for `class\s+\w+.*:\s*(ISystem|IJobEntity|IJobChunk|IComponentData)`
   - **BURST-004**: Grep for `\bList<|Dictionary<|HashSet<|Queue<|Stack<` (exclude `using` statements, `NativeList`, `NativeHashMap`)
   - **BURST-005**: Grep for `\b(virtual|abstract|override)\b` in structs with `[BurstCompile]`
   - **BURST-006**: Grep for `DynamicBuffer<`
   - **BURST-007**: Estimate struct size by counting fields (float4=16B, float=4B, int=4B, byte=1B, etc.). Flag if estimated > 128B.
   - **BURST-008**: Grep for `\.Complete\(\)` in files within system groups (exclude OnCreate, OnDestroy, initialization code)
   - **BURST-009**: Grep for `\bobject\b` as parameter type, `.ToString()` in Burst-attributed methods
   - **BURST-010**: Grep for `\b(try|catch|finally)\b` in Burst-compiled code

4. **Output**: Table with columns: File:Line | Rule | Severity | Description | Suggested Fix

5. **Summary**: Total issues by severity. PASS if 0 errors, WARN if only warnings, FAIL if any errors.

## False Positive Handling

- `bool` in MonoBehaviour, ScriptableObject, Editor classes → SKIP
- `string` in `[MenuItem]`, XML comments, `Debug.Log` (non-Burst) → SKIP
- `.Complete()` in `OnCreate()` or `OnStartRunning()` → SKIP (initialization is OK)
- `List<T>` in `using` statements or `NativeList` → SKIP
- Files under `Editor/` folders → SKIP entirely

See `references/burst-rules.md` for detailed patterns and exclusions.
