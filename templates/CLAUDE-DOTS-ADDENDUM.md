## DOTS Error Patterns

Append this section to your project's `CLAUDE.md` for quick reference.

### Burst Compilation Failures

| Pattern | Problem | Fix |
|---------|---------|-----|
| `bool` field | Not blittable in Burst | Use `byte` (0 = false, 1 = true) |
| `string` field | Managed type | Use `FixedString32Bytes` / `FixedString64Bytes` |
| `class` in ECS | Not blittable | Use `struct` |
| `List<T>` | Managed collection | `NativeList<T>` or `FixedList<T, N>` |
| `Dictionary<K,V>` | Managed collection | `NativeHashMap<K,V>` |
| `try/catch` | Not supported in Burst | Return error codes |
| `virtual/abstract` | Vtable dispatch | Direct calls or generics |
| `.ToString()` | Boxing | `FixedString` formatting |
| `object` parameter | Boxing | `<T> where T : unmanaged` |
| `?.` on Unity Object | Overloaded null check | Explicit `!= null` |

### Anti-Patterns Checklist

- [ ] No `DynamicBuffer` (use fixed-size components with mask)
- [ ] No `.Complete()` in Sensory/Brain/Locomotion/Vitals groups
- [ ] All `IComponentData` structs < 128 bytes
- [ ] Grid wrapping uses `& (Width - 1)` not `%`
- [ ] Only 1 ECB sync point per frame (`EndSimulationEntityCommandBufferSystem`)
- [ ] All `ISystem` / `IJobEntity` have `[BurstCompile]`
- [ ] No structural changes in hot-path groups
- [ ] Energy changes have conservation source/sink
- [ ] `[ReadOnly]` on all read-only component access in jobs
- [ ] No `Allocator.Temp` across job boundaries
- [ ] No `foreach` on EntityQuery (use `IJobEntity`)
- [ ] No `GetComponent<T>` inside jobs (use `ComponentLookup<T>`)

### Common Mistakes

```csharp
// WRONG: bool in component
public struct Health : IComponentData { public bool IsAlive; }
// RIGHT:
public struct Health : IComponentData { public byte IsAlive; }

// WRONG: .Complete() in hot path
public void OnUpdate(ref SystemState state) {
    jobHandle.Complete();  // blocks main thread!
    var nextJob = new NextJob{}.Schedule(state.Dependency);
}
// RIGHT: chain dependency
public void OnUpdate(ref SystemState state) {
    state.Dependency = new FirstJob{}.Schedule(state.Dependency);
    state.Dependency = new NextJob{}.Schedule(state.Dependency);
}

// WRONG: modulo grid wrapping
int wrapped = x % GridWidth;
// RIGHT: bitwise AND (GridWidth must be power-of-2)
int wrapped = x & (GridWidth - 1);
```
