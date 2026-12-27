# Domain model

The operator runs expeditions. A **departure** (trip) is one run of an itinerary, with a number of places, a price per person, guides, permits and equipment. The operations team needs answers to five questions:

1. Can this departure run? (permits, a lead guide, enough bookings, beds and seats for every night)
2. Who is on it, and what has each traveller paid?
3. Are the guides, the equipment and the transport free and in date?
4. What are the risks, and what changed since the last briefing?
5. What documents have gone to whom, and which version is current?

## Actors

- **Operations director.** Approves changes, cancels departures, reads the dashboard.
- **Trip planner.** Builds itineraries, opens sales, allocates guides, applies for permits.
- **Guide.** Leads or assists a departure; holds a first-aid certificate with an expiry date.
- **Traveller.** Books a place; carries a passport that must stay valid for 90 days after the trip.
- **Finance clerk.** Records payments and refunds.
- **Supplier.** Provides beds, vehicles, equipment or permit services; holds the contacts printed in the dossier.

## Business rules

- A place is priced when it is booked. Net payments never exceed that price. A payment reference is unique per booking.
- A refund follows notice: 100 % from 60 days before the trip, 50 % from 30 days, none after that. A trip cancelled by the operator refunds in full.
- A guide cannot be allocated to two overlapping departures, and needs a first-aid certificate that lasts to the last day.
- Travellers in a departure cannot exceed the group capacity the allocated guides can lead.
- Beds are reserved per night and cannot be overbooked; seats are reserved per departure day.
- A permit takes a number of working days. Weekends and the public holidays of the country do not count. An application that would finish after the trip starts is refused.
- A permit must stay valid until the trip ends.
- A departure is confirmed only when every permit is granted, a lead guide is allocated, the minimum number of travellers is booked, and every night with a stay has its beds.
- Equipment is issued once the departure is confirmed. Stock never goes negative, and a return is limited to what is out.
- A departure is completed only after it has ended and every item is back.

## Calculations

- **Price:** the price per person, fixed at booking. Balance: price less net payments.
- **Risk score:** the sum of the points of six factors, capped at 100. Altitude (up to 30), climate in the month of departure (up to 20, from Open-Meteo), permits not granted (25), no lead guide (20), a first-aid certificate that ends before the trip (15), and a group at 90 % or more of guide capacity (5). Levels: Low below 20, Moderate below 40, High below 60, Severe otherwise.
- **Climate:** the monthly mean, the lowest minimum, the average monthly precipitation and the average count of days with 1 mm or more, over five years.

## Documents

- **Travel dossier** per confirmed place: the trip, the itinerary, where the traveller sleeps and travels, the permits, the safety summary, the contacts and the payments.
- **Operational risk briefing** per trip: the score, the factors and the points behind it, and what the operator does next.
- **Booking statement** per place: every payment and refund, and the balance.

Each document is numbered (DOC-yyyy-nnnn), versioned per subject, and reprinted from its stored content.

## Demonstration story

The sample data are told as of 15 December 2026:

- **Dolomites Ridge Traverse** is confirmed: permits granted, Elena Rossi leads, six travellers booked; two of them still owe their balance.
- **Vatnajökull Glacier Crossing** is open: one permit applied for, one not yet applied for, no lead guide.
- **Lofoten Sea Kayak Week** is running: equipment out, one kayak left in stock.
- **Torres del Paine Circuit** is completed: every item returned.
- **Annapurna Base Camp Trek** is a draft: Nepal's permits not yet applied for; no public-holiday calendar for Nepal exists in the public service.
- **High Atlas Trek to Toubkal** is cancelled: the refuge permit was refused, and the two travellers were refunded in full.
