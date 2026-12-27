# Design rationale

## Why one window with panels

The operator works through a few repeated tasks: check the next departures, open a trip, record a payment, look something up, and issue a document. One window with a sidebar keeps those one click apart and keeps the context (the selected trip stays selected while the operator reads its bookings). Two concepts were weighed:

- **Panels in one window** (chosen): fast to move between, one place to hold the selection, and each panel is a set of named objects that one controller shows or hides.
- **A window per screen**: clearer for long tasks, but it multiplies the forms to keep in step and loses the selection when a window is closed.

Modal dialogs are used only for short entries (a traveller code, an amount, a reference), where a dialog interrupts the least.

## Why business rules sit in services and not in forms

Every rule a user can break is a rule of the business: a payment cannot exceed the price, a guide cannot be in two places, stock cannot go negative. Putting those rules in forms would mean the same rule in several places and no way to test it without a window. Services return a message for every refusal, so the same wording reaches the alert, the tour and the tests.

## Why transactions around every command

A departure touches many records: a booking, a payment, a guide, a stay, a permit, an audit entry. A refused step in the middle must not leave a half-booked place. Each command therefore runs in one transaction, and the checks run before anything is written where possible, so most refusals change nothing at all.

## Why immutable documents

A dossier or a statement that a traveller already holds must not change because the data changed later. Documents store the content they were issued with and are reprinted from it. A change in the data issues the next version and supersedes the earlier one, which is kept.

## Why recorded API answers in the tests

Tests that depend on a live service fail for reasons that are not the application's. Recorded answers keep the tests deterministic and let the demonstration data come from real answers. The live calls remain in the application and are tested for failure handling. The recording script is part of the project, so the answers can be refreshed.

## Why native printing for documents

4D's print forms produce PDF with the same forms the operator can preview, and the same forms are the layout. A document is then a designed page, not a screenshot. The cost is that layout changes need the generated forms rebuilt (`tools/build_forms.py`).

## Trade-offs accepted

- The screens are generated JSON, reviewed by reading and by one screenshot, not by an automated click-through.
- Single user, no sign-in: the deployment is a desktop installation.
- Public-holiday data is limited to what Nager.Date lists; where none exists, the permit lead time counts weekends only and says so.
- The risk score is an operational aid with transparent points, not a regulated assessment.
