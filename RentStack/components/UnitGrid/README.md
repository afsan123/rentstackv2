# UnitGrid

A building at a glance: floors as rows from the top floor down, units as tiles showing payment or occupancy status.

**Consumer provides:** `floors` (array, top floor first, each `{label, units: [{code, status}]}`), optional `lang`, optional `label` for screen readers, and a tap handler per tile that opens the unit sheet.

- Two views over the same grid: Payment (paid, due, partly paid, waiting, overdue) and Occupancy (occupied, vacant, notice given).
- Vacant units are dashed outlines so they read as empty space, not as a colour.
- Tiles are at least 56px tall and 88px wide; long floors wrap to a second line rather than scroll sideways.
- Each tile's accessible name is "unit code, status".

Don't: put amounts or tenant names on tiles; keep those in the unit sheet.
