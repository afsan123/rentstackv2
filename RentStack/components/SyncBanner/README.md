# SyncBanner

Tells staff and owners what is waiting to upload, so offline work is visible and never silently lost.

**Consumer provides:** `state` (`offline` | `failed` | `synced`), `count` of queued actions, optional `last` (time of last sync), and a Retry handler for `failed`.

- Sits directly under the app bar; never covers content.
- `synced` shows for 3 seconds after a sync, then hides.
- Money confirmations are not queued offline; the confirm button is disabled with "Needs internet to confirm".

Don't: block staff with a modal while offline.
