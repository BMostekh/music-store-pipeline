# Source: Spotify Tracks Dataset

| | |
| --- | --- |
| What | A second music catalogue: about 90,000 Spotify tracks with artist and album names, audio features and genre |
| Owner | Published on Hugging Face (`maharshipandya/spotify-tracks-dataset`); collected through Spotify's Web API. Owner here: repository owner |
| Download | `https://huggingface.co/datasets/maharshipandya/spotify-tracks-dataset/resolve/main/dataset.csv` (20 MB) into `data/spotify/dataset.csv` |
| Licence | The dataset card says BSD, but Spotify's developer terms may limit reuse. **Learning use only:** the rows stay in `data/` and the local database; never commit or publish them |
| Format | CSV with a header; the first column has no name (a row number, loaded as `column00`) |
| Loaded by | `scripts/load_spotify.sql` → `raw.spotify_tracks`, every column as text, with the technical columns |
| Profile | `scripts/profile_spotify.sql` |
| Access | Public download, no sign-up, no key |

## Grain and keys

`raw.spotify_tracks`: one row per track **per genre it was listed under**. Not unique on `track_id`.

## Profile (23 Dec 2026)

| Check | Result |
| --- | --- |
| Rows, distinct `track_id`, genres | 114,000 rows, 89,741 tracks, 114 genres |
| Tracks listed more than once | 16,641 (up to 9 times: once per genre) |
| Missing `artists` or `track_name` | 1 row each |
| Rows with several artists (`;`-separated) | 30,075 |
| Distinct single artist names | 29,858 (29,437 after normalising) |
| Non-numeric `popularity`, `duration_ms`; bad `explicit` | 0, 0, 0 |
| Chinook artists with the same name (case ignored) | 128 of 275 |

## Known problems

- **No artist IDs.** Artists are names in one text field, separated by `;`. The name itself is the
  source ID in `map_artist`, so two different artists with the same name cannot be told apart.
- **Duplicated tracks.** A track appears once per genre; deduplicate on `track_id` before any count.
- **Genres differ from Chinook's.** 114 Spotify genres (such as `acoustic`, `j-pop`) against 25 in
  Chinook; they are not mapped.
