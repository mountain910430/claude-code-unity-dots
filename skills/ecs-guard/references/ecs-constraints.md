# ECS Constraints Configuration

Edit this file to match your project's architecture.

## Hot-Path Groups

Systems in these groups must NOT perform structural changes or call `.Complete()`:

```
SpatialHashGroup
SensoryGroup
BrainGroup
LocomotionGroup
VitalsGroup
```

## Expected System Execution Order

Groups execute in this order each frame. Systems within a group can use `[UpdateBefore]`/`[UpdateAfter]` for internal ordering.

```
1. SpatialHashGroup      — Rebuild spatial hash
2. SensoryGroup          — Read environment, accumulate sensory input
3. BrainGroup            — Process inputs, generate behavior outputs
4. LocomotionGroup       — Apply movement, resolve collisions
5. VitalsGroup           — Update energy, health, aging, metabolism
6. ViralGroup            — Viral HGT diffusion and infection
7. ReproductionGroup     — Spawn offspring (ECB sync point here)
8. CleanupGroup          — Remove dead entities, cleanup
```

## ECB Sync Point

Only ONE `EntityCommandBufferSystem` should be used:
- `EndSimulationEntityCommandBufferSystem`
- Played back between `ReproductionGroup` and `CleanupGroup`

## Grid Dimensions

Grid dimensions MUST be power-of-2 for bitwise wrapping:
- Valid: 64, 128, 256, 512, 1024
- Invalid: 100, 200, 300, 500

## Energy Sources (for ECS-005)

Valid energy sources (energy can flow FROM these):
- `PlantEnergy` (grid cell plant energy)
- `AgentVitals.Energy` (prey energy on kill)
- `GlobalEnergyBudget` / `EnergyPool` (global reserve)
- `StomachContent` (digestion conversion)
- Corpse decay → PlantEnergy recycling

Energy must NEVER be created from nothing.

## Custom Constraints

Add project-specific constraints below:

```
# Example:
# NO_MANAGED_SINGLETON: Never use managed singletons in simulation
# MAX_QUERY_COMPONENTS: EntityQuery should reference ≤ 8 components
```
