# Source: MusicBrainz artist search

| | |
| --- | --- |
| What | A reference catalogue with stable artist IDs (MBIDs); we search it once per Chinook artist |
| Owner | MetaBrainz Foundation (musicbrainz.org). Owner here: repository owner |
| Endpoint | `https://musicbrainz.org/ws/2/artist/?query=artist:"<name>"&limit=5&fmt=json` |
| Licence | Core data (names, MBIDs) is CC0. Supplementary data is CC BY-NC-SA 3.0: we use only core fields |
| Format | JSON: `{"created", "count", "offset", "artists": [{"id", "name", "score", "type", "country", ...}]}` |
| Loaded by | `scripts/lookup_musicbrainz.py` (API → `data/raw/musicbrainz/artist_<ArtistId>.json`, unchanged), then `scripts/load_musicbrainz.sql` (→ `raw.musicbrainz_artist_search`, one row per file, JSON) |
| Access | No key. About 1 request per second per IP; above that, 503. The User-Agent must name the app, a version and a contact URL (the repository URL, never an email) |

## Grain and keys

`raw.musicbrainz_artist_search`: one row per Chinook artist looked up, key `chinook_artist_id`.
`stg_musicbrainz_candidates`: one row per candidate, up to 5 per artist, key (`chinook_artist_id`, `candidate_rank`).

## Profile

24 Dec 2026, after the full lookup:

| Check | Result |
| --- | --- |
| Artists looked up (files) | 275 of 275 |
| Second run | "0 looked up, 275 skipped": no API calls |
| Searches with no candidate | 81. 70 are combined credits ("&", ",", "feat."); the rest are spelling variants, joint credits written with "and", "/" or "E", and a TV series |
| Candidates kept (up to 5 per artist) | 468, all with distinct MBIDs |
| Candidates scored 100 | 194 |
| Type of the top candidate | Group 111, Person 77, Orchestra 2, Other 1, unknown 3 |
| Chinook artists matched | 186 (159 exact, 27 clear winner among same-name candidates) |

The full lookup took more than a dozen runs spread over 23 and 24 Dec 2026, because the service
answered most requests with 503 and runs stopped after 8 failed tries (or when the session closed).
Every run kept its files and the next one continued: 9, 12, 21, 66, 97, 133 and finally 275 artists.

## Known problems

- **Often busy.** On 23 Dec 2026 most requests got 503 with `Retry-After: 1` and
  `x-ratelimit-zone: global`: the whole service was busy. Waiting 1 s as told was not enough, so the
  script waits 5 to 60 s after a 503 (decision 17). The lookup resumes: finished artists are skipped.
- **Same name, different artists.** Search returns every artist with a matching name: two bands called
  "Accept" (Germany and Japan), four called "BackBeat". The matching rules decide (docs/entity-resolution.md).
- **Search results change.** The same query can return other candidates or scores later. The raw
  file keeps what we were given, with the time in `created`.
