---
name: ecs-guard
description: Validate ECS architectural constraints in Unity DOTS code. Use when the user asks to "check ECS architecture", "validate system order", "audit ECB usage", "check structural changes", "verify energy conservation", "check sync points", mentions "system execution order", "grid wrapping", or "ECB sync". Also trigger when reviewing newly written systems or major ECS refactors.
argument-hint: [file-or-directory-path]
allowed-tools: [Read, Glob, Grep, Bash]
---

# ECS Architecture Guard

Validate architectural invariants that keep a Unity DOTS simulation performant and correct.

## Arguments

Target path: $ARGUMENTS (defaults to `Assets/Scripts/**/*.cs` if empty)

## Constraints

| ID | Constraint | Severity |
|----|-----------|----------|
| ECS-001 | No structural changes in hot-path groups | ERROR |
| ECS-002 | Max 1 ECB sync point per frame | ERROR |
| ECS-003 | System group ordering compliance | WARN |
| ECS-004 | Grid wrapping uses bitwise AND, not modulo | ERROR |
| ECS-005 | Energy conservation (no free energy creation) | WARN |
| ECS-006 | No `.Complete()` in hot-path groups | WARN |
| ECS-007 | Missing `[BurstCompile]` on systems/jobs | WARN |

## Workflow

### ECS-001: Structural Changes in Hot-Path Groups

1. Grep for files with `[UpdateInGroup(typeof(` to identify which group each system belongs to.
2. For systems in hot-path groups (see `references/ecs-constraints.md`), grep for:
   - `EntityCommandBuffer` creation (`new EntityCommandBuffer`, `GetSingleton<`, `CreateCommandBuffer`)
   - Direct structural changes: `EntityManager.CreateEntity`, `EntityManager.DestroyEntity`, `EntityManager.AddComponent`, `EntityManager.RemoveComponent`, `EntityManager.SetComponentEnabled`
3. Flag any matches. Only `EndSimulationEntityCommandBufferSystem` should handle structural changes.

### ECS-002: ECB Sync Point Count

1. Grep all systems for ECB usage patterns:
   - `EntityCommandBufferSystem`
   - `GetSingleton<EndSimulationEntityCommandBufferSystem.Singleton>()`
   - `.CreateCommandBuffer(`
2. Count distinct playback points (different `EntityCommandBufferSystem` types).
3. Flag if more than 1 distinct sync point type is used across the frame pipeline.

### ECS-003: System Group Ordering

1. Grep for all `[UpdateInGroup(typeof(` attributes.
2. Also grep for `[UpdateBefore(typeof(` and `[UpdateAfter(typeof(` constraints.
3. Build a dependency map and verify against the expected order in `references/ecs-constraints.md`.
4. Flag systems missing `[UpdateInGroup]` entirely.
5. Flag conflicting `UpdateBefore`/`UpdateAfter` constraints.

### ECS-004: Grid Wrapping

1. Grep for modulo operations on grid coordinates:
   - `% GridWidth`, `% GridHeight`, `% gridWidth`, `% gridHeight`
   - `% cfg.GridWidth`, `% cfg.GridHeight`
   - `% width`, `% height` (in spatial hash context)
2. Flag any matches. Grid dimensions must be power-of-2, and wrapping must use `& (Width - 1)`.
3. Also check that grid dimension constants/configs are power-of-2 (256, 512, 1024, etc.).

### ECS-005: Energy Conservation

1. Grep for energy modification patterns:
   - `\.Energy\s*=\s*[0-9]` (setting energy to a literal positive value outside initialization)
   - `\.Energy\s*\+=` (adding energy without a corresponding source deduction)
2. For each match, read surrounding context to verify:
   - Energy increase has a corresponding decrease elsewhere (PlantEnergy, prey.Energy, GlobalEnergyBudget)
   - Initialization code (spawn, reset) is excluded
3. This is heuristic — flag suspicious patterns for human review.

### ECS-006: .Complete() in Hot-Path Groups

1. Identify hot-path systems (from ECS-001 group scan).
2. Grep for `.Complete()` in those files.
3. Exclude `OnCreate`, `OnDestroy`, `OnStartRunning`, `OnStopRunning`.
4. Flag remaining matches.

### ECS-007: Missing [BurstCompile]

1. Grep for `struct\s+\w+\s*:\s*(ISystem|IJobEntity|IJobChunk)` (partial match).
2. For each match, check if `[BurstCompile]` is present above the struct declaration.
3. Flag missing attributes.

## Output

Report grouped by constraint:
```
## ECS-001: Structural Changes in Hot-Path Groups
  PASS (or list of violations with File:Line)

## ECS-002: ECB Sync Points
  Found 1 sync point type (EndSimulationECBS) — PASS

...
```

Summary: total violations by severity, overall PASS/WARN/FAIL status.

## Configuration

Edit `references/ecs-constraints.md` to customize:
- Hot-path group names (default: SensoryGroup, BrainGroup, LocomotionGroup, VitalsGroup, SpatialHashGroup)
- Expected system execution order
- Additional project-specific constraints
