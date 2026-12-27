# External services

Three public services supply information the business does not own. Their answers are validated, stored with their provenance, and never decide a business outcome. Core operations work without them.

| Service | Used for | Key | Limits and terms |
|---|---|---|---|
| [OpenStreetMap Nominatim](https://nominatim.org) | Place names and coordinates of destinations (`Place`, `Destination`) | none | At most one request a second, with an identifying User-Agent. ODbL attribution in the footers. |
| [Open-Meteo](https://open-meteo.com) historical archive | Monthly climate per destination (`ClimateMonth`), for the risk score | none | Free for non-commercial use; CC BY 4.0 attribution. |
| [Nager.Date](https://date.nager.at) | Public holidays by country (`PublicHoliday`), used by permit lead times | none | Free. Islamic holidays such as Eid are not listed. No calendar exists for Nepal (HTTP 204). |

## How requests are made

Every request goes through `Http.getJSON`, which uses the 4D HTTP client, a 15-second timeout, and a provenance row in `ApiLog` (service, URL, time, status, outcome). A failed request returns a message and changes nothing. A damaged answer (a missing field, a malformed date, arrays of different lengths) is refused by the parser.

## Recorded answers

`tools/record_fixtures.sh` records the real answers into `Resources/fixtures`:

- six Nominatim search results, one per destination;
- six Open-Meteo archives, 1 January 2021 to 31 December 2025, at the coordinates of the first Nominatim result;
- Nager.Date holidays for 2026 and 2027 for Italy, Iceland, Norway, Chile and Morocco.

The demonstration data and the tests read these files, so they run without a network and are reproducible. Each record names its source and the date it was recorded.

## Live requests

The services make live requests: `GeoAPI.search` (address search), `WeatherAPI.refresh` (climate of a destination, stored in `ClimateMonth`) and `HolidayAPI.refresh` (holidays of a country and year, stored in `PublicHoliday`). The automated run makes one live request to each service and checks the answer; the last run received answers from all three. A request to an unreachable address fails cleanly and is logged. The screens do not yet offer a button for the refresh functions.
