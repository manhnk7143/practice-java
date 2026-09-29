# R26037 — Review validation of Framework Image initialization

**Bug fix** · `POST /v1/api/analysis/framework/initialize` · `sAdmin` only

## 1. Screens

- **Basic Information > Framework** → `Init Data Load` button → popup, tick Platform (`Refiner`/`Builder`/`Hub`/`Knowledge Lake`/`Router`) → `Create` → calls the API.
- **Basic Information > Framework Image** → `Use Y/N` column, toggles `Use` ⇄ `Unused`.

## 2. Current behaviour & problem

**As-is** — the init API fetches the cluster's images that are currently `Use` (`USE_YN='Y'`), compares their names against the built-in catalog, and inserts whatever is missing.

**Problem** — switching an image to `Unused` keeps it out of the cluster's image list, so it looks missing and is queued for insert. But the insert step checks for a duplicate name **regardless of Use/Unused** → conflict → `err.17.alreadyExist` (400) → **the whole transaction is rolled back**, taking other clusters down with it.

**Requirement** — `Unused` images are excluded from the insert target, and initialization must not flip their `Use Y/N` back on.

## 3. Root cause

| Step | Query | `useYn` filter |
|---|---|---|
| Existence check (`initializeFrameworkImage`) | `retrieveAnalysisImageListByCluster` | **yes** — `img.useYn='Y'` in the LEFT JOIN → the `Unused` row never joins, `clusterId = null` → `isExist = false` |
| Validation (`insertAnalysisImage`) | `existsByNameAndCluster` | **no** → finds the duplicate → throws |

## 4. Fix

Drop the `USE_YN = 'Y'` filter in `BuiltinImageRepository.retrieveAnalysisImageListByCluster`:

```diff
  LEFT JOIN AnlyEnvImgMgmt img ON init.analysisEnvImgNm = img.analysisEnvImgNm
       AND init.imgUsage = img.imgUsage
-      AND img.useYn = 'Y'
```

Keep `fw.useYn='Y'` / `init.useYn='Y'`. No DB, API or UI change.

## 5. Verify

1. Switch an image to `Unused` → run `Init Data Load` again → no error, `Use Y/N` stays `Unused`.
2. A new catalog image still gets inserted while an `Unused` image exists.
3. Run it 2–3 times in a row → no duplicate rows.
4. Add a new cluster → it receives every image. Regular users are still blocked.

## 6. Open Questions

| # | Question | Status |
|---|---|---|
| 1 | The existence check keys on 4 fields (`clusterId`+name+`imgUsage`+`frameworkType`) while validation keys on 2 (name+`clusterId`) → if the catalog holds two images with the same name but different `imgUsage`, it **still fails after the fix**. Does that case exist? | Open |
| 2 | Deletion is a hard delete (`deleteById`, no `DEL_YN`) → a deleted image gets recreated by initialization. Is that acceptable? | Open |
| 3 | At the end of the flow the catalog `useYn` is set to `'N'` for platform `GENTEXT` → it can only be initialized once, and `GENTEXT` is not even in the UI popup. Dead code? | Open |
| 4 | The requirement notes "Need to confirm with Manager Park" — anything still unsettled? | Open |

## 7. References

Requirement **R26037** · DAP Platform / Sprint#5 Requirements (WIRE-Wiki), 2026-08-31.
Code: `FrameworkServiceImpl:261` → `AnalysisImageServiceImpl:215`. Fix at `BuiltinImageRepository:52-54`.
Detailed scenarios: `R26037_scenario-vi.md`.
