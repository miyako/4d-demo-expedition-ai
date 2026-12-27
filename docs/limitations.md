# Limitations

These are the things the application does not do yet, or does only partly. They are listed so that nobody mistakes them for finished work.

## Interface

- **Dark appearance** is a second window generated from the same layout, chosen by the preference or the system appearance. Only part of it has been seen on screen; the other windows, the lists and the charts still need a full visual check.
- **Accent colour** is stored in the preferences but not applied to the screens.
- **Data entry screens** are missing for trips, legs, travellers, guides, suppliers, accommodation and vehicles. Those records are created by the services and the sample data. The screens can act on existing records: open sales, confirm, start, complete, cancel, book, record payments, issue documents and risk briefings, and move equipment.
- **Guide allocation, permits, beds and seats** are operations of the services and are tested, but have no screen controls yet.
- **Analysis** is two tables with bars. Charts, utilisation over time, timelines, scheduling boards, Kanban boards and geographic views are not built.
- **Saved searches and search history** are not built. The search results export to CSV.
- **Hero animations** are not used.
- **Screens have been checked once visually**, not by an automated click-through.

## Data and rules

- **Weather forecasts** are not used in the risk score. The score uses the historical climate of the month of departure.
- **Public holidays** exist only for the countries Nager.Date lists. Nepal has none, so permit lead times there count weekends only, and the application says so.
- **Islamic holidays** are not listed by the public source.
- **Currency** is euro only.
- **Live refreshes** of the public services are available in the services but not on a screen.
- **Concurrency**: one operator at a time. Saves detect a changed record and ask for a reload; locking and conflict review for several users are not built.

## Platform and deployment

- **Single user, no sign-in, no roles.** Every action is available to whoever opens the application.
- **macOS only** has been run. Windows and Linux are untested.
- **The demonstration reset** deletes every record after a confirmation. It is a demonstration tool and would not be offered in production.

## Documents

- **PDF** is produced by 4D's native printing. The pages were checked as rendered images in this environment, not in several PDF readers.
- **Charts** in documents are not included yet.
- **Signatures** are not part of the documents.
