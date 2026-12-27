// Documents issued from the data: a travel dossier for each confirmed place, a risk briefing for each trip and a booking statement.
// Each document's content is built from persisted records and stored with it. A document with unchanged content is not issued
// again, new content issues the next version, and a reprint uses the stored content, so it matches the original.
singleton Class constructor()

// Issues the document (or finds the current one) and writes its PDF into $folder.
Function issue($kind : Text; $refID : Integer; $folder : 4D.Folder) : Object
	var $r : Object:=cs.Db.me.atomic(This; This._record; [$kind; $refID])
	var $doc : 4D.Entity
	var $file : 4D.File
	var $p : Object
	If (Not($r.success))
		return $r
	End if
	$doc:=ds.IssuedDocument.get($r.documentID)
	$file:=$folder.file($doc.number+".pdf")
	$p:=cs.PdfRenderer.new().render($doc.snapshot; $file; {number: $doc.number; issuedOn: $doc.issuedOn; version: $doc.version; footer: "Expedition operations. Fictional demonstration data."})
	If (Not($p.success))
		return {success: False; message: $p.message}
	End if
	cs.Db.me.atomic(This; This._filed; [$r.documentID; $file.platformPath])
	return {success: True; documentID: $r.documentID; existing: $r.existing; number: $doc.number; file: $file; pages: $p.pages; message: $r.message+" "+$p.message}

Function _filed($documentID : Integer; $path : Text) : Object
	var $doc : 4D.Entity:=ds.IssuedDocument.get($documentID)
	cs.Db.me.require($doc#Null; "Choose a document.")
	$doc.file:=$path
	cs.Db.me.save($doc)
	return {}

Function _record($kind : Text; $refID : Integer) : Object
	var $db : cs.Db:=cs.Db.me
	var $snap : Object
	var $fingerprint : Text
	var $latest : 4D.Entity
	var $old : 4D.Entity
	var $version : Integer
	var $doc : 4D.Entity
	$snap:=This._content($kind; $refID)
	$fingerprint:=JSON Stringify($snap)
	$latest:=ds.IssuedDocument.query("kind = :1 and refID = :2 and status = :3"; $kind; $refID; "issued").first()
	If (($latest#Null) && ($latest.fingerprint=$fingerprint))
		return {documentID: $latest.ID; existing: True; message: $latest.number+" already holds this content."}
	End if
	$version:=ds.IssuedDocument.query("kind = :1 and refID = :2"; $kind; $refID).length+1
	For each ($old; ds.IssuedDocument.query("kind = :1 and refID = :2 and status = :3"; $kind; $refID; "issued"))
		$db.move($old; ["issued"]; "superseded"; "Replaced by version "+String($version))
	End for each
	$doc:=$db.create("IssuedDocument"; {number: $db.nextNumber("DOC"); kind: $kind; title: $snap.title; tripID: $snap.tripID; refID: $refID; version: $version; status: "issued"; issuedOn: cs.Clock.me.today(); fingerprint: $fingerprint; snapshot: $snap})
	$db.audit($doc; "issued"; ""; "issued"; $kind+" version "+String($version))
	return {documentID: $doc.ID; existing: False; message: $doc.number+" issued as version "+String($version)+"."}

Function _content($kind : Text; $refID : Integer) : Object
	Case of
		: ($kind="dossier")
			return This._dossier($refID)
		: ($kind="risk")
			return This._risk($refID)
		: ($kind="statement")
			return This._statement($refID)
		Else
			cs.Db.me.fail("Unknown kind of document: "+$kind+".")
	End case
	return {}

// ------------------------------------------------------------- content

// The travel dossier of one confirmed place.
Function _dossier($bookingID : Integer) : Object
	var $b : 4D.Entity:=ds.Booking.get($bookingID)
	var $t : 4D.Entity
	var $blocks : Collection:=[]
	var $leg; $tp; $stay : 4D.Entity
	var $ride; $risk; $lead : 4D.Entity
	var $seen : Collection:=[]
	var $text; $when; $what : Text
	cs.Db.me.require($b#Null; "Choose a booking.")
	cs.Db.me.require($b.status="confirmed"; $b.number+" is "+$b.status+"; a dossier is issued for a confirmed place.")
	$t:=$b.trip
	$lead:=ds.Allocation.query("tripID = :1 and role = :2 and status = :3"; $t.ID; "lead"; "assigned").first()
	$blocks.push({t: "h"; text: "Your trip"})
	$blocks.push({t: "kv"; label: "Destination"; value: $t.destination.name+", "+$t.destination.region+" ("+$t.destination.countryCode+")"})
	$blocks.push({t: "kv"; label: "Dates"; value: cs.Fmt.me.day($t.startOn)+" to "+cs.Fmt.me.day($t.endOn)})
	$blocks.push({t: "kv"; label: "Difficulty"; value: $t.difficulty})
	$blocks.push({t: "kv"; label: "Group"; value: String(cs.CapacityService.me.travellersBooked($t.ID))+" travellers, led by "+(($lead=Null) ? "a guide to be confirmed" : $lead.guide.name)})
	$blocks.push({t: "h"; text: "Itinerary"})
	$blocks.push({t: "head3"; cols: ["Leg and dates"; "Nights"; "What the group does"]})
	For each ($leg; $t.legs.orderBy("seq"))
		$when:="Leg "+String($leg.seq)+", "+cs.Fmt.me.day($leg.startOn)
		$what:=$leg.destination.name+" - "+$leg.activity
		$blocks.push({t: "row3"; cols: [$when; String($leg.nights); $what]})
	End for each
	$blocks.push({t: "h"; text: "Where you sleep and how you travel"})
	$blocks.push({t: "head3"; cols: ["Leg"; "Dates"; "Stay and transport"]})
	For each ($leg; $t.legs.orderBy("seq"))
		$stay:=ds.AccommodationStay.query("legID = :1 and status = :2"; $leg.ID; "confirmed").first()
		$ride:=ds.TransportBooking.query("legID = :1 and status = :2"; $leg.ID; "confirmed").first()
		$text:=($stay=Null) ? "No bed booked for this leg" : ($stay.accommodation.name+", "+String($stay.beds)+" beds")
		If ($ride#Null)
			$text:=$text+"; transport "+$ride.vehicle.name+", "+String($ride.seats)+" seats"
		End if
		$blocks.push({t: "row3"; cols: ["Leg "+String($leg.seq); String(Day of($leg.startOn))+" "+cs.Fmt.me.monthName(Month of($leg.startOn))+", "+String($leg.nights)+" nights"; $text]})
	End for each
	$blocks.push({t: "h"; text: "Permits for the route"})
	$blocks.push({t: "head3"; cols: ["Permit"; "Status"; "Issuer and validity"]})
	For each ($tp; $t.requirements)
		$blocks.push({t: "row3"; cols: [$tp.permit.name; $tp.status; $tp.permit.issuer+(($tp.validUntil=!00-00-00!) ? "" : (", valid until "+cs.Fmt.me.day($tp.validUntil)))]})
	End for each
	$blocks.push({t: "h"; text: "Safety"})
	$risk:=ds.RiskAssessment.query("tripID = :1 and status = :2"; $t.ID; "issued").first()
	If ($risk=Null)
		$blocks.push({t: "p2"; text: "No risk briefing is issued for this trip yet. The operator issues one before departure."})
	Else
		$blocks.push({t: "p2"; text: "Current risk briefing "+$risk.number+": "+$risk.level+", score "+String($risk.score)+" out of 100. The briefing lists the facts behind the score."})
	End if
	$blocks.push({t: "p2"; text: "Entry: your passport must be valid until "+cs.Fmt.me.day($t.endOn+90)+", 90 days after the trip ends."})
	$blocks.push({t: "h"; text: "Contacts on the route"})
	$blocks.push({t: "head3"; cols: ["Supplier"; "Contact"; "E-mail"]})
	For each ($stay; ds.AccommodationStay.query("tripID = :1 and status = :2"; $t.ID; "confirmed"))
		If ($seen.indexOf($stay.accommodation.supplierID)<0)
			$seen.push($stay.accommodation.supplierID)
			$blocks.push({t: "row3"; cols: [$stay.accommodation.supplier.name; $stay.accommodation.supplier.contactName; $stay.accommodation.supplier.email]})
		End if
	End for each
	$blocks.push({t: "row3"; cols: ["Operations desk"; "Duty manager"; "ops@expedition.example"]})
	$blocks.push({t: "h"; text: "Your payments"})
	$blocks.push({t: "kv"; label: "Price"; value: cs.Fmt.me.money($b.price)})
	$blocks.push({t: "kv"; label: "Paid"; value: cs.Fmt.me.money(cs.BookingService.me.netPaid($b.ID))})
	$blocks.push({t: "kv"; label: "Balance to pay"; value: cs.Fmt.me.money(cs.BookingService.me.balance($b.ID))})
	$blocks.push({t: "p4"; text: "Keep this dossier with your passport. Questions go to the operations desk, quoting "+$b.number+" and "+$t.number+"."})
	return {title: "Travel dossier"; subtitle: $t.name+", "+cs.Fmt.me.day($t.startOn)+" to "+cs.Fmt.me.day($t.endOn); party: $b.traveller.name+" ("+$b.traveller.nationality+")"; reference: $b.number; tripID: $t.ID; blocks: $blocks}

// The operational risk briefing of one trip, as the facts stand now.
Function _risk($tripID : Integer) : Object
	var $t : 4D.Entity:=ds.Trip.get($tripID)
	var $a : Object
	var $f : Object
	var $blocks : Collection:=[]
	var $advice : Text
	cs.Db.me.require($t#Null; "Choose a trip.")
	$a:=cs.RiskService.me.assess($tripID)
	$blocks.push({t: "kpi"; items: [{label: "Score"; value: String($a.score)+" / 100"}; {label: "Level"; value: $a.level}; {label: "Travellers booked"; value: String(cs.CapacityService.me.travellersBooked($tripID))}; {label: "Guide capacity"; value: String(cs.CapacityService.me.groupCapacity($tripID))}]})
	$blocks.push({t: "h"; text: "Factors"})
	$blocks.push({t: "head3"; cols: ["Factor"; "Points"; "What it shows"]})
	For each ($f; $a.factors)
		$blocks.push({t: "row3"; cols: [$f.factor; String($f.points); $f.detail]})
	End for each
	$blocks.push({t: "h"; text: "What the operator does next"})
	Case of
		: ($a.level="Low")
			$advice:="Proceed with the normal briefing to the group."
		: ($a.level="Moderate")
			$advice:="Brief the group on the factors above before departure and keep the guide ratio under review."
		: ($a.level="High")
			$advice:="Resolve the factors above before confirming the departure. Reissue this briefing when they change."
		Else
			$advice:="Do not confirm the departure until the factors above are resolved. A severe briefing needs the director's review."
	End case
	$blocks.push({t: "p4"; text: $advice+" The score adds the points of each factor; it is an operational aid, not a regulated assessment."})
	return {title: "Operational risk briefing"; subtitle: $t.name+", "+cs.Fmt.me.day($t.startOn)+" to "+cs.Fmt.me.day($t.endOn); party: "Operations desk"; reference: $t.number; tripID: $tripID; blocks: $blocks}

// The statement of one place: every payment and refund, and the balance as of today.
Function _statement($bookingID : Integer) : Object
	var $b : 4D.Entity:=ds.Booking.get($bookingID)
	var $p : 4D.Entity
	var $blocks : Collection:=[]
	var $running : Real
	cs.Db.me.require($b#Null; "Choose a booking.")
	$blocks.push({t: "h"; text: "The place"})
	$blocks.push({t: "kv"; label: "Booking"; value: $b.number+", "+$b.status})
	$blocks.push({t: "kv"; label: "Trip"; value: $b.trip.number+", "+$b.trip.name})
	$blocks.push({t: "kv"; label: "Price per person"; value: cs.Fmt.me.money($b.price)})
	$blocks.push({t: "h"; text: "Payments and refunds"})
	$blocks.push({t: "head"; cols: ["Date"; "Reference"; "Method"; "Amount"; "Balance"]})
	For each ($p; $b.payments.orderBy("receivedOn"))
		$running:=$running+$p.amount
		$blocks.push({t: "row"; cols: [cs.Fmt.me.day($p.receivedOn); $p.reference; $p.method; cs.Fmt.me.money($p.amount); cs.Fmt.me.money($b.price-$running)]})
	End for each
	$blocks.push({t: "total"; cols: ["Balance to pay"; ""; ""; ""; cs.Fmt.me.money($b.price-$running)]})
	$blocks.push({t: "p4"; text: "Refunds are shown as negative amounts. Each refund follows the notice given: 100 % from 60 days before the trip, 50 % from 30 days, and none after that."})
	return {title: "Booking statement"; subtitle: "As of "+cs.Fmt.me.day(cs.Clock.me.today())+", for "+$b.trip.name; party: $b.traveller.name; reference: $b.trip.number; tripID: $b.tripID; blocks: $blocks}
