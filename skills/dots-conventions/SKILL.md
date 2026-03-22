---
name: dots-conventions
description: Unity DOTS coding conventions and best practices reference. Apply automatically when writing or reviewing any DOTS/ECS code including ISystem, IJobEntity, IJobChunk, IComponentData, EntityQuery, or Burst-compiled code. Also apply when creating new systems, components, jobs, or aspects.
user-invocable: false
---

# Unity DOTS Conventions

Background knowledge for writing correct, performant Unity DOTS code.

## Component Design

- **Size limit**: Each `IComponentData` struct < 128 bytes. Split larger data across components.
- **No managed types**: No `bool` (use `byte`), `string` (use `FixedString`), `class`, `List<T>`.
- **Store derived values**: Pre-compute expensive calculations (e.g., `CosHalfFov = cos(angle/2)`) to avoid per-frame recomputation.
- **Alignment**: Pack fields for minimal padding. Group same-size types together.
- **Tag components**: Empty `IComponentData` structs for archetype differentiation — zero memory cost.

## System Design

- **Always `[BurstCompile]`** on `partial struct` implementing `ISystem`.
- **Chain `state.Dependency`**: Never call `.Complete()` mid-pipeline. Pass dependency through job scheduling: `state.Dependency = myJob.ScheduleParallel(query, state.Dependency)`.
- **One ECB per frame**: Only `EndSimulationEntityCommandBufferSystem`. No structural changes in Sensory/Brain/Locomotion groups.
- **Lifecycle methods**: `OnCreate` for setup (queries, cached lookups). `OnUpdate` for per-frame logic. `OnDestroy` for cleanup.
- **RequireForUpdate**: Use `state.RequireForUpdate<T>()` in `OnCreate` to skip updates when no matching entities exist.

## Job Design

- **Prefer `IJobEntity`** over `IJobChunk` for simple iteration. `IJobChunk` only when you need chunk-level operations.
- **`[ReadOnly]`** on all read-only component access in job struct. This enables parallel scheduling.
- **Minimize job struct size**: Pass `NativeArray`/`ComponentLookup` by reference. Don't copy large data into the job struct.
- **`ScheduleParallel`** for independent per-entity work. `Schedule` (single-thread) only when entities interact.

## Naming Conventions

| Element | Convention | Example |
|---------|-----------|---------|
| Private field | `_camelCase` | `_spatialHash` |
| Public field | `PascalCase` | `MaxSpeed` |
| System | `PascalCase` + `System` suffix | `BrainSystem` |
| Job | `PascalCase` + `Job` suffix | `MovementJob` |
| Component | `PascalCase` noun | `AgentVitals` |
| Aspect | `PascalCase` + `Aspect` suffix | `CreatureAspect` |
| System Group | `PascalCase` + `Group` suffix | `LocomotionGroup` |

## Memory Patterns

- **`Allocator.Temp`**: Single-frame, auto-disposed. Use for within-method scratch data. NEVER pass across job boundaries.
- **`Allocator.TempJob`**: Multi-frame (up to 4 frames). For job input/output. Dispose after job completes.
- **`Allocator.Persistent`**: Manual lifetime. For caches, spatial hashes, long-lived data. Dispose in `OnDestroy`.
- **`FixedList`**: Stack-allocated, bounded size. Use for small known-max collections (e.g., `FixedList32Bytes<float>`).
- **`NativeArray`**: Contiguous memory. Prefer over `NativeList` when size is known at allocation.

## Grid & Spatial

- **Grid wrapping**: Always use bitwise AND: `x & (GridWidth - 1)`. Grid dimensions must be power-of-2.
- **Spatial hash**: Rebuild every frame. Read via singleton. Cell size should be >= largest entity interaction radius.
- **Coordinate conversion**: `cellX = (int)(posX / CellSize)`, then wrap with `& (GridSize - 1)`.

## Anti-Patterns

| Don't | Do Instead |
|-------|-----------|
| `bool` field in component | `byte` with 0/1 |
| `string` in component | `FixedString32Bytes` |
| `class MySystem : ISystem` | `struct MySystem : ISystem` |
| `List<Entity>` in job | `NativeList<Entity>` |
| `?.` null-coalescing on Unity Object | Explicit `!= null` check |
| `foreach` on EntityQuery | `IJobEntity` with `ScheduleParallel` |
| `GetComponent<T>` in job | Pass data via job struct / `ComponentLookup<T>` |
| `EntityManager.CreateEntity` in hot path | ECB deferred command |
| `% GridWidth` for wrapping | `& (GridWidth - 1)` |
| `.Complete()` between jobs | Chain `state.Dependency` |
| `DynamicBuffer` (if banned) | Fixed-size components with mask |
| `Allocator.Temp` across jobs | `Allocator.TempJob` |
| `virtual` method in Burst struct | Direct call or generic |
| `try/catch` in Burst | Error codes / conditional |
| `object` parameter in Burst | Generic `<T> where T : unmanaged` |
