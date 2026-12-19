# Sourdough notes

A starter is a living thing, and **patience** matters more than *precision*. Keep the
jar at `24 C`, feed it twice a day, and read the [baker's guide](https://example.com) when in doubt.

## Weekend bake

### Ingredients

- 500 g bread flour
  - plus a little rice flour for dusting
- 350 g water
- 100 g active starter

### Checklist

- [x] Feed the starter the night before
- [-] Bulk ferment, with folds every 30 minutes
- [ ] Shape and rest in the fridge

#### Timing

> The dough is ready when it jiggles like jelly.

```lua
local function scale(grams, factor)
  return math.floor(grams * factor + 0.5)
end
```

| Stage      | Time   | Temp  |
| ---------- | ------ | ----- |
| Bulk       | 5 h    | 24 C  |
| Cold proof | 12 h   | 4 C   |

---
