// Rows and text for the screens, read from the persisted records. The views hold no business rules: they show what the services decided.
singleton Class constructor()

// The four figures at the top of the dashboard, with the labels that describe them.
Function kpis() : Collection
	var $owed : Real
	var $b : 4D.Entity
	var $t : Collection:=["open"; "confirmed"; "running"]
	For each ($b; ds.Booking.query("status = :1 and trip.status in :2"; "confirmed"; $t))
		$owed+=cs.BookingService.me.balance($b.ID)
	End for each
	return [{label: "Departures on sale, confirmed or running"; value: String(ds.Trip.query("status in :1"; $t).length)}; {label: "Travellers booked on them"; value: String(ds.Booking.query("status = :1 and trip.status in :2"; "confirmed"; $t).length)}; {label: "Still to be paid"; value: cs.Fmt.me.money($owed)}; {label: "Equipment to reorder"; value: String(cs.EquipmentService.me.lowStock().length)}]

// Departures that are on sale, confirmed or running, soonest first.
Function departures() : Collection
	var $out : Collection:=[]
	var $t : 4D.Entity
	For each ($t; ds.Trip.query("status in :1"; ["open"; "confirmed"; "running"]).orderBy("startOn"))
		$out.push({id: $t.ID; number: $t.number; name: $t.name; dates: cs.Fmt.me.day($t.startOn)+" to "+cs.Fmt.me.day($t.endOn); status: $t.status; sold: String(cs.CapacityService.me.travellersBooked($t.ID))+" of "+String($t.maxTravellers); left: String(cs.CapacityService.me.placesLeft($t.ID))})
	End for each
	return $out

// Things that need attention before the next departure: permits, certificates, stock, risk and payments.
Function alerts() : Collection
	var $out : Collection:=[]
	var $today : Date:=cs.Clock.me.today()
	var $x : 4D.Entity
	var $item : Object
	For each ($x; ds.TripPermit.query("status in :1"; ["required"; "applied"]))
		If (($x.trip.status="open") || ($x.trip.status="confirmed"))
			If (($x.trip.startOn-$today)<=120)
				$out.push({kind: "Permit"; detail: $x.trip.number+": "+$x.permit.name+" is "+$x.status+"; the trip starts "+cs.Fmt.me.day($x.trip.startOn)+"."})
			End if
		End if
	End for each
	For each ($x; ds.Allocation.query("status = :1"; "assigned"))
		If ($x.guide.firstAidUntil<$x.trip.endOn)
			$out.push({kind: "Certificate"; detail: $x.guide.name+" is allocated to "+$x.trip.number+" but the first-aid certificate ends "+cs.Fmt.me.day($x.guide.firstAidUntil)+"."})
		End if
	End for each
	For each ($item; cs.EquipmentService.me.lowStock())
		$out.push({kind: "Stock"; detail: $item.name+": "+String($item.stock)+" left, reorder at "+String($item.reorderLevel)+"."})
	End for each
	For each ($x; ds.RiskAssessment.query("status = :1 and level in :2"; "issued"; ["High"; "Severe"]))
		If (($x.trip.status="open") || ($x.trip.status="confirmed") || ($x.trip.status="running"))
			$out.push({kind: "Risk"; detail: $x.trip.number+": "+$x.level+" risk, score "+String($x.score)+" ("+$x.number+")."})
		End if
	End for each
	For each ($x; ds.Booking.query("status = :1 and trip.status in :2"; "confirmed"; ["open"; "confirmed"; "running"]))
		If ((($x.trip.startOn-$today)<=60) && (cs.BookingService.me.balance($x.ID)>0))
			$out.push({kind: "Payment"; detail: $x.number+" ("+$x.traveller.name+") still owes "+cs.Fmt.me.money(cs.BookingService.me.balance($x.ID))+" for "+$x.trip.number+"."})
		End if
	End for each
	return $out

Function trips() : Collection
	var $out : Collection:=[]
	var $t : 4D.Entity
	For each ($t; ds.Trip.all().orderBy("startOn"))
		$out.push({id: $t.ID; number: $t.number; name: $t.name; destination: $t.destination.name; dates: cs.Fmt.me.day($t.startOn)+" to "+cs.Fmt.me.day($t.endOn); status: $t.status; sold: String(cs.CapacityService.me.travellersBooked($t.ID))+"/"+String($t.maxTravellers)})
	End for each
	return $out

// The plain text the trip inspector shows: itinerary, permits, guides, risk and money.
Function tripDetail($tripID : Integer) : Text
	var $t : 4D.Entity:=ds.Trip.get($tripID)
	var $lines : Collection:=[]
	var $leg; $tp; $al : 4D.Entity
	var $risk : 4D.Entity
	var $nl : Text:=Char(13)
	If ($t=Null)
		return "Choose a trip to see its itinerary, permits, guides, risk and money."
	End if
	$lines.push($t.number+" "+$t.name+", "+$t.destination.name+" ("+$t.destination.region+")")
	$lines.push("Dates: "+cs.Fmt.me.day($t.startOn)+" to "+cs.Fmt.me.day($t.endOn)+". Status: "+$t.status+".")
	$lines.push("Places: "+String(cs.CapacityService.me.travellersBooked($tripID))+" of "+String($t.maxTravellers)+" sold; guides can lead "+String(cs.CapacityService.me.groupCapacity($tripID))+".")
	$lines.push("")
	$lines.push("Itinerary")
	For each ($leg; $t.legs.orderBy("seq"))
		$lines.push("  Leg "+String($leg.seq)+", "+cs.Fmt.me.day($leg.startOn)+": "+$leg.destination.name+", "+String($leg.nights)+" nights. "+$leg.activity)
	End for each
	$lines.push("")
	$lines.push("Permits")
	For each ($tp; $t.requirements)
		$lines.push("  "+$tp.permit.name+": "+$tp.status+(($tp.validUntil=!00-00-00!) ? "" : (", valid until "+cs.Fmt.me.day($tp.validUntil))))
	End for each
	$lines.push("")
	$lines.push("Guides")
	For each ($al; $t.allocations.query("status = :1"; "assigned"))
		$lines.push("  "+$al.guide.name+" ("+$al.role+"), first aid until "+cs.Fmt.me.day($al.guide.firstAidUntil)+(($al.guide.firstAidUntil<$t.endOn) ? " (ends before the trip)" : ""))
	End for each
	$risk:=ds.RiskAssessment.query("tripID = :1 and status = :2"; $tripID; "issued").first()
	$lines.push("")
	$lines.push("Risk briefing: "+(($risk=Null) ? "none issued yet" : ($risk.number+", "+$risk.level+", score "+String($risk.score)+" out of 100")))
	return $lines.join($nl)

// The bookings of one trip, with what each traveller has paid and still owes.
Function bookings($tripID : Integer) : Collection
	var $out : Collection:=[]
	var $b : 4D.Entity
	For each ($b; ds.Booking.query("tripID = :1"; $tripID).orderBy("number"))
		$out.push({id: $b.ID; number: $b.number; traveller: $b.traveller.name; status: $b.status; balance: ($b.status="confirmed") ? cs.Fmt.me.money(cs.BookingService.me.balance($b.ID)) : "—"})
	End for each
	return $out

Function search($q : Object) : Collection
	var $out : Collection:=[]
	var $run : Object
	var $row : Object
	$run:=cs.SearchService.me.run($q)
	For each ($row; $run.rows)
		$out.push({id: $row.id; type: $row.type; label: $row.label; detail: $row.detail; status: $row.status; date: (($row.date=!00-00-00!) ? "" : cs.Fmt.me.day($row.date)); row: $row})
	End for each
	return $out

Function stock() : Collection
	var $out : Collection:=[]
	var $e : 4D.Entity
	var $s : Real
	For each ($e; ds.Equipment.all().orderBy("name"))
		$s:=cs.EquipmentService.me.stock($e.ID)
		$out.push({id: $e.ID; code: $e.code; name: $e.name; category: $e.category; stock: String($s); reorder: String($e.reorderLevel); status: ($s<$e.reorderLevel) ? "Reorder" : "OK"})
	End for each
	return $out

Function documents() : Collection
	var $out : Collection:=[]
	var $d : 4D.Entity
	For each ($d; ds.IssuedDocument.all().orderBy("number desc"))
		$out.push({id: $d.ID; number: $d.number; kind: $d.kind; title: $d.title; trip: $d.snapshot.reference; version: String($d.version); issued: cs.Fmt.me.day($d.issuedOn); status: $d.status; file: $d.file; refID: $d.refID})
	End for each
	return $out

// Travellers, departures, fill and revenue of each destination, from the records (cancelled departures are left out of departures and fill).
Function byDestination() : Collection
	var $out : Collection:=[]
	var $d : 4D.Entity
	var $travellers; $capacity : Integer
	var $revenue : Real
	var $fill : Real
	For each ($d; ds.Destination.all().orderBy("name"))
		$travellers:=ds.Booking.query("trip.destinationID = :1 and status = :2"; $d.ID; "confirmed").length
		$capacity:=ds.Trip.query("destinationID = :1 and status != :2"; $d.ID; "cancelled").sum("maxTravellers")
		$revenue:=ds.Booking.query("trip.destinationID = :1 and status = :2"; $d.ID; "confirmed").sum("price")
		$fill:=($capacity>0) ? (100*$travellers/$capacity) : 0
		$out.push({id: $d.ID; destination: $d.name; departures: String(ds.Trip.query("destinationID = :1 and status != :2"; $d.ID; "cancelled").length); travellers: String($travellers); fill: cs.Fmt.me.pct($fill); revenue: cs.Fmt.me.money($revenue)})
	End for each
	return $out

// Departures, travellers and a bar per month of departure, in date order. Bars show one block per two travellers.
Function byMonth() : Collection
	var $out : Collection:=[]
	var $keys : Collection:=[]
	var $rows : Object:={}
	var $t : 4D.Entity
	var $key : Text
	var $bar : Text
	var $i : Integer
	For each ($t; ds.Trip.query("status != :1"; "cancelled").orderBy("startOn"))
		$key:=String(Year of($t.startOn); "0000")+"-"+String(Month of($t.startOn); "00")
		If ($keys.indexOf($key)<0)
			$keys.push($key)
			$rows[$key]:={departures: 0; travellers: 0}
		End if
		$rows[$key].departures:=$rows[$key].departures+1
		$rows[$key].travellers:=$rows[$key].travellers+ds.Booking.query("tripID = :1 and status = :2"; $t.ID; "confirmed").length
	End for each
	For each ($key; $keys)
		$bar:=""
		For ($i; 1; Round($rows[$key].travellers/2; 0))
			$bar:=$bar+"█"
		End for
		$out.push({month: Substring($key; 1; 4)+" "+cs.Fmt.me.monthName(Num(Substring($key; 6; 2))); departures: String($rows[$key].departures); travellers: String($rows[$key].travellers); bar: $bar})
	End for each
	return $out
