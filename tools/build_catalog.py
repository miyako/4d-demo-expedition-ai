#!/usr/bin/env python3
"""Generates Project/Sources/catalog.4DCatalog and docs/data-model.md (deterministic UUIDs).

Edit the TABLES and RELATIONS below, then run this script; do not edit the generated files."""
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

# I integer, R real, B boolean, D date, A text(255), T long text, O object; ! unique, ^ indexed
TYPES = {"I": 4, "R": 6, "B": 1, "D": 8, "A": 10, "T": 14, "O": 21}
LABEL = {"I": "integer", "R": "real", "B": "boolean", "D": "date", "A": "text", "T": "long text", "O": "object"}

TABLES = {
 "Destination": ("A place the trips visit, with its altitude and hazard profile. Coordinates come from OpenStreetMap or from the demonstration data.",
   "code:A! name:A^ countryCode:A region:A latitude:R longitude:R altitude:R hazard:A geoSource:A geocodedAt:A"),
 "Supplier": ("A company that provides beds, vehicles, equipment or permit services.",
   "code:A! name:A^ kind:A^ city:A countryCode:A contactName:A email:A rating:R"),
 "Accommodation": ("Beds at a destination, offered by a supplier.",
   "code:A! name:A supplierID:I destinationID:I beds:I pricePerBedNight:R"),
 "Vehicle": ("Transport at a destination: vehicle, boat or flight, with its seats.",
   "code:A! name:A supplierID:I destinationID:I mode:A seats:I pricePerSeat:R"),
 "Guide": ("Staff who lead or assist trips. Certification and group size limit what they may do.",
   "code:A! name:A^ role:A maxGroup:I firstAidUntil:D dayRate:R languages:A active:B"),
 "Equipment": ("Expedition equipment. Stock is the sum of its movements, never a stored figure.",
   "code:A! name:A^ category:A reorderLevel:R unitValue:R"),
 "Permit": ("A permit a destination requires, with its issuer, cost, lead time and validity.",
   "code:A! destinationID:I name:A issuer:A cost:R leadDays:I validDays:I"),
 "Traveller": ("A person who travels, with the safety and entry information the operator must hold.",
   "code:A! name:A^ nationality:A birthDate:D passportNumber:A passportExpiresOn:D email:A emergencyContact:A medicalNotes:T dietary:A"),
 "Trip": ("A departure of an itinerary, with its capacity, price and lifecycle.",
   "number:A! destinationID:I name:A status:A^ startOn:D endOn:D minTravellers:I maxTravellers:I pricePerPerson:R difficulty:A createdOn:D openedOn:D confirmedOn:D completedOn:D cancelledOn:D cancelReason:A"),
 "Leg": ("One stage of an itinerary: where the group is, for how many nights, and what it does.",
   "tripID:I seq:I destinationID:I startOn:D nights:I activity:A distanceKm:R"),
 "AccommodationStay": ("Beds reserved for one leg at one accommodation.",
   "legID:I tripID:I accommodationID:I beds:I startOn:D nights:I cost:R status:A^"),
 "TransportBooking": ("Seats reserved for one leg on one vehicle.",
   "legID:I tripID:I vehicleID:I seats:I departOn:D cost:R status:A^"),
 "Allocation": ("A guide assigned to a trip for a period. A guide cannot be allocated to two overlapping trips.",
   "tripID:I guideID:I role:A status:A^ startOn:D endOn:D"),
 "Booking": ("A traveller's place on a trip. The price is fixed when the place is booked.",
   "number:A! tripID:I travellerID:I status:A^ price:R createdOn:D cancelledOn:D cancelReason:A"),
 "Payment": ("Money received for a booking, or refunded as a negative amount. Net payments never exceed the price.",
   "number:A! bookingID:I amount:R receivedOn:D method:A reference:A dedupeKey:A!"),
 "TripPermit": ("A permit a trip needs. Application and grant are dated; lead time counts working days.",
   "tripID:I permitID:I status:A^ appliedOn:D dueOn:D grantedOn:D validUntil:D dedupeKey:A!"),
 "RiskAssessment": ("A versioned operational risk briefing. An issued version is never changed.",
   "number:A! tripID:I version:I status:A^ issuedOn:D score:R level:A fingerprint:T factors:O"),
 "Equipment": ("Expedition equipment. Stock is the sum of its movements, never a stored figure.", "code:A! name:A^ category:A reorderLevel:R unitValue:R"),
 "EquipmentMovement": ("Ledger of every stock change: receipt, issue to a trip or return to stock.",
   "equipmentID:I tripID:I onDay:D quantity:R reason:A^"),
 "ClimateMonth": ("Monthly climate of a destination, averaged over several years, from Open-Meteo.",
   "destinationID:I month:A^ meanTempC:R minTempC:R precipMm:R rainDays:I years:I source:A fetchedAt:A dedupeKey:A!"),
 "PublicHoliday": ("Public holidays by country, cached from Nager.Date. Permit lead times skip them.",
   "countryCode:A^ date:D name:A source:A fetchedAt:A dedupeKey:A!"),
 "Place": ("Geocoding cache: an address query and the coordinates OpenStreetMap returned for it.",
   "queryText:A! label:A latitude:R longitude:R countryCode:A source:A fetchedAt:A"),
 "IssuedDocument": ("A document issued from the data, with the content it was issued with. Reprints use the stored content, so a later change in the data does not change an issued document.", "number:A! kind:A^ title:A tripID:I refID:I version:I status:A^ issuedOn:D fingerprint:T file:T snapshot:O"),
 "AuditEntry": ("Who changed which state, and when.",
   "atTime:A entity:A^ entityID:I action:A fromState:A toState:A detail:A"),
 "Counter": ("Number sequences.", "name:A! current:I"),
 "ApiLog": ("Provenance of every external request.", "service:A^ url:T fetchedAt:A httpStatus:I success:B detail:A"),
 "AppMeta": ("Data file metadata.", "metaKey:A! metaValue:A"),
}

R = """Accommodation.supplierID Supplier supplier accommodations
Accommodation.destinationID Destination destination accommodations
Vehicle.supplierID Supplier supplier vehicles
Vehicle.destinationID Destination destination vehicles
Permit.destinationID Destination destination permits
Trip.destinationID Destination destination trips
Leg.tripID Trip trip legs
Leg.destinationID Destination destination legs
AccommodationStay.legID Leg leg stays
AccommodationStay.tripID Trip trip stays
AccommodationStay.accommodationID Accommodation accommodation stays
TransportBooking.legID Leg leg transports
TransportBooking.tripID Trip trip transports
TransportBooking.vehicleID Vehicle vehicle transports
Allocation.tripID Trip trip allocations
Allocation.guideID Guide guide allocations
Booking.tripID Trip trip bookings
Booking.travellerID Traveller traveller bookings
Payment.bookingID Booking booking payments
TripPermit.tripID Trip trip requirements
IssuedDocument.tripID Trip trip documents
TripPermit.permitID Permit permit tripRequirements
RiskAssessment.tripID Trip trip riskAssessments
EquipmentMovement.equipmentID Equipment equipment movements
EquipmentMovement.tripID Trip trip equipmentMovements
ClimateMonth.destinationID Destination destination climate"""

RELATIONS = [(*l.split()[0].split("."), *l.split()[1:]) for l in R.splitlines()]


def u(p, t, f=0):
    return f"{p}{t:03d}{f:04d}".ljust(32, "0")


names, info, out, idx = list(TABLES), {}, [], []
out.append('<?xml version="1.0" encoding="UTF-8"?>\n<!DOCTYPE base SYSTEM "http://www.4d.com/dtd/2007/base.dtd" >\n<base name="Expedition" uuid="%s" collation_locale="en-gb">\n\t<schema name="DEFAULT_SCHEMA"/>' % u("E", 9))


def index(t, f, unique, typ):
    ti, fields = info[t]
    idx.append(f'\t<index kind="regular" unique_keys="{str(unique).lower()}" uuid="{u("C",ti,fields[f])}" type="{typ}">\n\t\t<field_ref uuid="{u("F",ti,fields[f])}" name="{f}">\n\t\t\t<table_ref uuid="{u("A",ti)}" name="{t}"/>\n\t\t</field_ref>\n\t</index>')


def parse(t):
    for c in TABLES[t][1].split():
        n, k = c.split(":")
        yield n, k[0], "!" in k, "^" in k


for ti, t in enumerate(names, 1):
    fields = {"ID": 1}
    out.append(f'\t<table name="{t}" uuid="{u("A",ti)}" id="{ti}">\n\t\t<field name="ID" uuid="{u("F",ti,1)}" type="4" unique="true" autosequence="true" not_null="true" id="1"/>')
    for fi, (n, k, uniq, _) in enumerate(parse(t), 2):
        fields[n] = fi
        x = ' unique="true"' if uniq else ""
        if k == "A":
            x += ' limiting_length="255"'
        x += ' blob_switch_size="2147483647"' if k == "O" else ' never_null="true"'
        out.append(f'\t\t<field name="{n}" uuid="{u("F",ti,fi)}" type="{TYPES[k]}"{x} id="{fi}"/>')
    out.append(f'\t\t<primary_key field_name="ID" field_uuid="{u("F",ti,1)}"/>\n\t</table>')
    info[t] = (ti, fields)

for t in names:
    index(t, "ID", True, 7)
    fks = {r[1] for r in RELATIONS if r[0] == t}
    for n, k, uniq, ix in parse(t):
        if uniq:
            index(t, n, True, 7)
        elif ix or n in fks:
            index(t, n, False, 3)

for ri, (m, fk, o, n1, nn) in enumerate(RELATIONS, 1):
    mi, mf = info[m]
    oi, _ = info[o]
    out.append(f'\t<relation name_Nto1="{n1}" name_1toN="{nn}" uuid="{u("D",ri)}" auto_load_Nto1="false" auto_load_1toN="false" integrity="reject" state="1">\n\t\t<related_field kind="source">\n\t\t\t<field_ref uuid="{u("F",mi,mf[fk])}" name="{fk}"><table_ref uuid="{u("A",mi)}" name="{m}"/></field_ref>\n\t\t</related_field>\n\t\t<related_field kind="destination">\n\t\t\t<field_ref uuid="{u("F",oi,1)}" name="ID"><table_ref uuid="{u("A",oi)}" name="{o}"/></field_ref>\n\t\t</related_field>\n\t</relation>')

out += idx
out.append('\t<base_extra>\n\t\t<journal_file journal_file_enabled="false"/>\n\t</base_extra>\n</base>')
(ROOT / "Project/Sources/catalog.4DCatalog").write_text("\n".join(out) + "\n")

md = ["# Data model", "",
      f"{len(names)} tables and {len(RELATIONS)} relations. Generated by `tools/build_catalog.py` together with `Project/Sources/catalog.4DCatalog`; edit the script, not this file.", "",
      "Every table has an auto-incremented integer primary key `ID`. Relations refuse the deletion of a parent that still has children.", "",
      "```mermaid", "erDiagram"]
md += [f"    {o} ||--o{{ {m} : {nn}" for m, fk, o, n1, nn in RELATIONS] + ["```", ""]
for t in names:
    md += [f"## {t}", "", TABLES[t][0], "", "| Field | Type | Notes |", "|---|---|---|"]
    fk = {r[1]: r[2] for r in RELATIONS if r[0] == t}
    md += [f"| {n} | {LABEL[k]} | {('unique' if uq else '')}{('→ ' + fk[n]) if n in fk else ''} |" for n, k, uq, _ in parse(t)] + [""]
(ROOT / "docs/data-model.md").write_text("\n".join(md))
print(len(names), "tables", len(RELATIONS), "relations")
