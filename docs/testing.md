# Testing and evidence

## Run

```bash
tools/test.sh
```

Runs on a fresh data file, headless, and then reopens the same file; with the 4D version named in the script. The compile and the tests run one after the other: when they ran at the same time, 4D crashed once in the compile step, and three sequential runs in a row then passed. Results are written to `validation-out/tests/results.txt`, and the compile record to `validation-out/compile.json`.

## Results

The last run: **177 of 177 checks passed**, and the reopen run passed both of its checks, and the project compiled with 0 errors and 0 warnings for both processors. The record is in [test-results.txt](evidence/test-results.txt) and [compile.json](evidence/compile.json).

## What the checks cover

| Group | Checks |
|---|---|
| Calendar and formatting | Working days skip weekends and public holidays; dates and money format. |
| External answers | Recorded Nominatim, Open-Meteo and Nager.Date answers parse; damaged answers are refused; an unreachable service gives a message and a log row. |
| Demonstration data | Counts; each trip is in its story status; no booking paid beyond its price; no negative stock; permits granted and guides sufficient on confirmed trips; no bed or seat overbooked; every item out on the Torres trip is back. |
| Capacity | Beds free on overlapping nights; the rule for nights that only touch; seats per departure day; a stay beyond the beds, a vehicle of another destination, and a hut in another destination are refused. |
| Permits | Late applications refused; permit applied and granted; a permit that would expire before the trip is refused; refusal needs a reason; only an application can be granted. |
| Guides | First-aid certificate that ends before the trip; inactive guides; roles; no double allocation; no overlapping allocation; release. |
| Bookings | Draft trips take no bookings; no guide means no places; duplicates; full trips; passport rule; price fixed at booking. |
| Payments and refunds | Payments above zero; a reference is required; a repeated reference is recorded once; overpayment refused; balance; refund percentages 100, 50 and 0 by notice; a refund never exceeds what was paid. |
| Trips | Start rule; minimum and maximum; itinerary contiguity and dates; opening requires legs and a price; confirmation requires permits and guides; start and completion dates; cancellation needs a reason; departures list only trips with room. |
| Equipment | Stock is receipts less issues; no more than in stock; issue only for a confirmed or running trip; return limited to what is out; low stock listed. |
| Risk | Score between 0 and 100; score equals the sum of its factors; unchanged facts give the same briefing; new facts give the next version and supersede the earlier one, which keeps its facts. |
| Search | Text match; status filter; date range; amount range; CSV export with header and one line per row. |
| Documents | PDFs written and valid; unchanged content not reissued; cancelled places have no dossier; a changed statement is version two; tables repeat their heading and lose no rows. |
| Guided tour | Eight steps; each behaves as the tour says; refused steps change nothing. |
| Analysis | Destinations are listed; the destinations and the months add up to the confirmed places; revenue is the price of the confirmed places; months are in date order; a bar shows one block per two travellers. |
| Preferences | Defaults; a saved value is read back; unknown names and values are refused; a damaged file falls back to the defaults; dark and light appearance choose their window. |
| Live services | Four checks against the real services: the address service answers with places, the climate service answers with twelve months, the holiday service answers with holidays, and every request is logged. A network that is down gives a clean message, which the check accepts. |
| Transactions | A failure half-way leaves no record behind. |
| Reopen | A second run on the same data file finds the figures the first run left (a fingerprint of payments, bookings, movements, risk scores, prices and allocations), and creates no demonstration data again. |
| Reset | A reset restores the data; two resets give identical figures. |

## What is not tested

- The window is not clicked by an automated run. It was checked by starting the application: the light window showed the sidebar, the four figures and the lists; the dark window showed its sidebar and lower panel. A full capture of the dark window was not obtained, because other windows covered it. The buttons run the same services the tests cover, and the tour runs them as well.
- The printed pages were checked by reading the rendered images and the extracted text, not in other PDF readers.
- The live checks depend on the public services being reachable on the day of the run; when they are not, the run reports that instead of an answer.
- The application has been run on macOS only.

## Sample documents

[travel-dossier.pdf](evidence/samples/travel-dossier.pdf), [risk-briefing.pdf](evidence/samples/risk-briefing.pdf) and [booking-statement.pdf](evidence/samples/booking-statement.pdf) are the documents the test run wrote.
