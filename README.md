# Expedition: adventure travel operations

A native 4D 21.3 desktop application for an adventure-travel operator. It runs departures from draft to completion: itinerary, permits, guides, beds and seats, travellers, payments, equipment, risk briefings and PDF documents. External information comes from OpenStreetMap, Open-Meteo and Nager.Date. The data are fictional, and the business is fictional.

**Site:** <https://miyako.github.io/4d-demo-expedition-ai/> · **Brochure:** [PDF](site/public/Expedition-brochure.pdf)

## What it does

- **Dashboard.** Four figures and two lists: departures on sale, travellers booked, money still owed, equipment to reorder, and what needs attention before the next departure (permits, certificates, stock, risk, payments).
- **Trips.** Each departure has an itinerary of legs, permit requirements, a guide allocation, reserved beds and seats, and a risk briefing. The lifecycle is draft, open, confirmed, running, completed, or cancelled. Each step is refused until its checks pass.
- **Bookings and payments.** A place is priced when it is booked. A payment can never take the total above the price, and a repeated payment reference is recorded once.
- **Equipment.** Stock is the sum of a ledger of receipts, issues and returns. It can never go negative.
- **Search.** Text across trips, bookings, travellers, guides, destinations and suppliers, with filters for type, status, dates and amounts, and CSV export.
- **Documents.** A travel dossier per place, a risk briefing per trip, and a booking statement per place. Each is numbered, versioned, and reprinted from its stored content with native 4D print forms.
- **Guided tour.** Eight steps through real operations, including the refusals that the rules are meant to produce.
- **Analysis.** Figures by destination (departures, travellers, fill and revenue) and by month of departure, all computed from the records.
- **Preferences.** Appearance (system, light or dark), start panel and accent colour. Kept in the user's preferences folder, outside the business data.

## Install and launch

1. Install 4D 21.3 or later on macOS.
2. Clone this repository and open `Project/Expedition.4DProject`.
3. The first start creates a data file and fills it with the demonstration data, as of 15 December 2026. Start again and the data are kept.
4. **Demonstration ▸ Reset demonstration data** restores the sample data after a confirmation.

## Verify

```bash
tools/test.sh
```

The script regenerates the catalog, compiles the project for both processors, and then runs the automated tests headless on a new data file. The last run is in [docs/evidence/test-results.txt](docs/evidence/test-results.txt): 177 checks, all passing. A second run reopens the same data file and checks that its figures are unchanged ([reopen-results.txt](docs/evidence/reopen-results.txt)). The compile record is [docs/evidence/compile.json](docs/evidence/compile.json).

```bash
tools/record_fixtures.sh
```

Re-records the answers of the three public services into `Resources/fixtures`. The tests and the demonstration data use those recorded answers, so they run without a network.

## Documentation

| | |
|---|---|
| [Architecture](docs/architecture.md) | [Domain model](docs/domain-model.md) |
| [Data model](docs/data-model.md) (generated) | [External services](docs/apis.md) |
| [Design rationale](docs/design.md) | [User guide](docs/user-guide.md) |
| [Testing and evidence](docs/testing.md) | [Limitations](docs/limitations.md) |
| [Sample documents](docs/evidence/samples/) | |

## Limitations in brief

The application is single-user, has no sign-in, and has been run on macOS only. A dark window is generated from the same layout and chosen by the appearance preference, but its colours have been checked only in part, and the accent colour is stored, not applied. Several operations are available through services and tests but not yet through screens. The screens have been checked visually once, not clicked through by an automated run. The full list is in [docs/limitations.md](docs/limitations.md).

## Build record

- **Work time:** the session ran from 08:19 to 11:07 JST on 27 December 2026, about 2 hours 48 minutes. The 4D application was requested at 09:48, so its work took about 1 hour 19 minutes of that.
- **Tokens:** the conversation's context held 724,646 tokens at 11:07, 72 % of its window. The tools used for this session do not report the total tokens spent over the whole session.
