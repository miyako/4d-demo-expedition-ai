# User guide

## The window

The sidebar switches between the panels: **Dashboard**, **Trips**, **Search**, **Equipment**, **Documents** and **Guided tour**. The message line at the bottom reports the result of the last action. A refusal appears as an alert with the reason.

## Dashboard

Four figures: departures on sale, confirmed or running; travellers booked on them; the money still to be paid; and the equipment to reorder. Below them, the departures soonest first, and the list of what needs attention: permits due, certificates that end before a trip, stock below its reorder level, high risk, and payments due within 60 days of departure.

## Trips

Choose a trip in the list. The inspector shows the itinerary, the permits, the guides, the risk briefing and the money. The bookings of the trip are listed on the right.

- **Open sales** makes the trip bookable. It needs an itinerary and a price.
- **Confirm** checks every permit, the lead guide, the minimum number of travellers, and the beds for every night.
- **Start trip** and **Complete** follow the dates. A trip is completed only when every item of equipment is back.
- **Cancel trip** asks for a reason, refunds every confirmed booking in full, and releases guides and beds.
- **Book traveller** asks for a traveller code, for example TRV-001.
- **Record payment** works on the chosen booking. It asks for the amount and a reference; a repeated reference is recorded once.
- **Issue risk briefing** issues a new version when the facts have changed, and otherwise says so.
- **Dossier** and **Statement** issue the document for the chosen booking into the Documents folder and show it on disk.

## Search

Type any of: text, type (Trip, Booking, Traveller, Guide, Destination, Supplier), status, dates (ISO, for example 2027-06-01), and amounts. **Search** runs it; **Export CSV** writes the results to a file and shows it.

## Equipment

The list shows the stock, the reorder level and whether an item needs reordering. **Receive delivery**, **Issue to trip** and **Return from trip** ask for a code, a trip number and a quantity.

## Documents

Every issued document, newest first. **Show PDF on disk** reveals the file. **Reprint** issues the document again from its stored content.

## Analysis

Two tables. **By destination** shows the departures, the travellers, the fill of the departures (travellers against places offered, cancelled departures left out), and the revenue of confirmed places. **By month of departure** shows the departures and travellers that start in each month, with one block per two travellers.

## Guided tour

Eight steps, in order. **Do this step** runs the operation the step describes and shows the result. Some steps are meant to be refused: the rule is the lesson, and nothing changes.

## Preferences

The appearance is **system** (the default), **light** or **dark**; the start panel is one of the sidebar entries. Preferences are stored in the user's Application Support folder for 4D, outside the business data. A damaged preferences file is replaced by the defaults.

## Demonstration data

**Demonstration ▸ Reset demonstration data** replaces every record with the sample data after a confirmation. Records you add are lost.
