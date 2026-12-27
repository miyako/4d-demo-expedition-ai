// The guided tour: eight steps through real operations. Each step shows a screen and runs the operation that demonstrates it.
// Refusals are part of the demonstration: a step that is meant to be refused must be refused, and it must change nothing.
singleton Class constructor()

Function steps() : Collection
	var $s : Collection:=[]
	$s.push({title: "The operator's week"; text: "Four figures and two lists show what needs attention before the next departure: permits, certificates, stock, risk and money. Nothing on this screen is typed in; every figure comes from the records."; panel: "dashboard"; expectation: "done"})
	$s.push({title: "A departure that is ready"; text: "The Dolomites traverse is confirmed. Its permit is granted, a lead guide is allocated, and every night and every seat is reserved. The inspector lists the itinerary, the permits, the guides and the risk briefing."; panel: "trips"; expectation: "done"})
	$s.push({title: "Why the departure is safe"; text: "The risk briefing scores the facts an operator can act on. Issuing it again with unchanged facts gives the same document, which is then shown in Documents."; panel: "documents"; expectation: "done"})
	$s.push({title: "A place that is refused"; text: "The Dolomites traverse has room and a guide, but this traveller's passport expires before the 90-day rule allows. The booking is refused, and nothing is recorded."; panel: "trips"; expectation: "refused"})
	$s.push({title: "Money that cannot exceed the price"; text: "A payment larger than the balance is refused, so no traveller can be charged more than the price of the place."; panel: "trips"; expectation: "refused"})
	$s.push({title: "Search the records"; text: "Search covers trips, bookings, travellers, guides, destinations and suppliers, with filters for type, status, dates and amounts. Results open the records they came from."; panel: "search"; expectation: "done"})
	$s.push({title: "Stock that cannot go negative"; text: "Only one double sea kayak is in stock after the Lofoten issue. Taking out two is refused, and the stock ledger does not change."; panel: "equipment"; expectation: "refused"})
	$s.push({title: "Documents that do not change"; text: "Issuing a traveller's dossier again, with unchanged content, gives the same numbered document. A changed record gives the next version and keeps the earlier one as it was issued."; panel: "documents"; expectation: "done"})
	return $s

// Runs step $i and reports what happened. $folder receives any PDF the step writes.
Function run($i : Integer; $folder : 4D.Folder) : Object
	var $step : Object:=This.steps()[$i-1]
	var $r : Object
	var $trip : 4D.Entity
	var $p : 4D.Entity
	var $b : 4D.Entity
	cs.Db.me.require(($i>=1) && ($i<=8); "Choose a step from 1 to 8.")
	$trip:=ds.Trip.query("name = :1"; "Dolomites Ridge Traverse").first()
	Case of
		: ($i=1)
			$r:={success: True; message: "The figures are read from the records."}
		: ($i=2)
			$r:={success: True; message: $trip.number+" is "+$trip.status+" with "+String(cs.CapacityService.me.travellersBooked($trip.ID))+" travellers booked."}
		: ($i=3)
			$r:=cs.DocumentService.me.issue("risk"; $trip.ID; $folder)
		: ($i=4)
			$p:=ds.Traveller.query("code = :1"; "TRV-026").first()
			$r:=cs.BookingService.me.book($trip.ID; $p.ID)
		: ($i=5)
			$b:=ds.Booking.query("travellerID = :1 and status = :2"; ds.Traveller.query("code = :1"; "TRV-005").first().ID; "confirmed").first()
			$r:=cs.BookingService.me.pay($b.ID; cs.BookingService.me.balance($b.ID)+500; "bank transfer"; "TOUR-OVERPAY")
		: ($i=6)
			$r:=cs.SearchService.me.run({text: "dolomites"; type: ""; status: ""; from: !00-00-00!; to: !00-00-00!; min: 0; max: 0})
			$r:={success: $r.rows.length>0; message: String($r.rows.length)+" records match "+Char(34)+"dolomites"+Char(34)+"."}
		: ($i=7)
			$r:=cs.EquipmentService.me.issue(ds.Trip.query("name = :1"; "Lofoten Sea Kayak Week").first().ID; ds.Equipment.query("code = :1"; "EQP-KAY").first().ID; 2)
		: ($i=8)
			$p:=ds.Traveller.query("code = :1"; "TRV-001").first()
			$b:=ds.Booking.query("travellerID = :1 and status = :2"; $p.ID; "confirmed").first()
			$r:=cs.DocumentService.me.issue("dossier"; $b.ID; $folder)
	End case
	return {step: $i; title: $step.title; success: $r.success; expectation: $step.expectation; panel: $step.panel; message: String($r.message); trip: ($i<=3) ? $trip.number : ""}
