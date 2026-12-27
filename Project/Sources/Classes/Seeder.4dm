// Demonstration data: one consistent, deterministic dataset written through the services, so the rules of the
// application hold for the sample data as they hold for a user. Answers of the public services come from the
// fixtures in Resources/fixtures, recorded on 2026-12-27 by tools/record_fixtures.sh. Businesses, people and
// contact details are fictional. The data file keeps the working date 15 December 2026, the day the story is told.
singleton Class constructor()

// Creates the demonstration data in an empty data file. A file that already holds data is left alone.
Function ensure() : Object
	If (ds.Destination.all().length>0)
		return {success: True; seeded: False; message: "The data file already holds data; nothing was changed."}
	End if
	return This._run()

// Clears every table and rebuilds the demonstration data. Used by the demonstration reset only.
Function reset() : Object
	This._erase()
	return This._run()

Function _run() : Object
	var $r : Object:=cs.Db.me.atomic(This; This._populate; [])
	cs.Clock.me.release()
	return {success: $r.success; seeded: $r.success; message: $r.success ? "Demonstration data created." : $r.message; where: $r.where}

// Deletes records one by one, children before parents, so that no relation is left pointing at nothing.
Function _erase()
	var $n : Text
	var $e : 4D.Entity
	var $status : Object
	For each ($n; ["EquipmentMovement"; "IssuedDocument"; "RiskAssessment"; "Payment"; "TripPermit"; "Booking"; "TransportBooking"; "AccommodationStay"; "Allocation"; "Leg"; "Trip"; "ClimateMonth"; "PublicHoliday"; "Traveller"; "Permit"; "Guide"; "Equipment"; "Vehicle"; "Accommodation"; "Supplier"; "Destination"; "Place"; "AuditEntry"; "Counter"; "ApiLog"; "AppMeta"])
		For each ($e; ds[$n].all())
			$status:=$e.drop()
			cs.Db.me.require($status.success; "The "+$n+" record could not be cleared ("+String($status.statusText)+").")
		End for each
	End for each

Function _populate() : Object
	cs.Clock.me.pretend(!2026-05-20!)
	This._travellers()
	This._equipment()
	This._destinations()
	This._climate()
	This._holidays()
	This._suppliers()
	This._fleet()
	This._guides()
	This._permits()
	This._tripDolomites()
	This._tripIceland()
	This._tripLofoten()
	This._tripTorres()
	This._tripAnnapurna()
	This._tripAtlas()
	cs.Clock.me.setWorkingDate("2026-12-15")
	return {success: True}

// ----------------------------------------------------------------- helpers

Function _id($class : Text; $code : Text) : Integer
	var $e : 4D.Entity:=ds[$class].query("code = :1"; $code).first()
	cs.Db.me.require($e#Null; "Demonstration data refers to a missing "+$class+" "+$code+".")
	return $e.ID

Function _ok($r : Object)
	cs.Db.me.require($r.success; String($r.message))

Function _fixture($name : Text) : Variant
	var $f : 4D.File:=File("/RESOURCES/fixtures/"+$name+".json")
	cs.Db.me.require($f.exists; "The recorded answer "+$name+" is missing.")
	return JSON Parse($f.getText())

Function _legID($tripID : Integer; $seq : Integer) : Integer
	return ds.Leg.query("tripID = :1 and seq = :2"; $tripID; $seq).first().ID

Function _tripPermitID($tripID : Integer; $permitCode : Text) : Integer
	return ds.TripPermit.query("tripID = :1 and permitID = :2"; $tripID; This._id("Permit"; $permitCode)).first().ID

Function _newTrip($v : Object) : Integer
	var $r : Object
	cs.Clock.me.pretend($v.created)
	$r:=cs.TripService.me.create({name: $v.name; destinationID: This._id("Destination"; $v.destination); startOn: $v.startOn; endOn: $v.endOn; minTravellers: $v.min; maxTravellers: $v.max; pricePerPerson: $v.price; difficulty: $v.difficulty})
	This._ok($r)
	return $r.tripID

Function _leg($tripID : Integer; $destination : Text; $startOn : Date; $nights : Integer; $activity : Text; $km : Real)
	This._ok(cs.TripService.me.addLeg($tripID; {destinationID: This._id("Destination"; $destination); startOn: $startOn; nights: $nights; activity: $activity; distanceKm: $km}))

Function _book($tripID : Integer; $traveller : Text; $paid : Real; $ref : Text) : Integer
	var $r : Object:=cs.BookingService.me.book($tripID; This._id("Traveller"; $traveller))
	This._ok($r)
	If ($paid>0)
		This._ok(cs.BookingService.me.pay($r.bookingID; $paid; "bank transfer"; $ref))
	End if
	return $r.bookingID

Function _pay($bookingID : Integer; $amount : Real; $ref : Text)
	This._ok(cs.BookingService.me.pay($bookingID; $amount; "bank transfer"; $ref))

Function _guide($tripID : Integer; $code : Text; $role : Text)
	This._ok(cs.AllocationService.me.assign($tripID; This._id("Guide"; $code); $role))

Function _stay($legID : Integer; $accommodation : Text; $beds : Integer)
	This._ok(cs.TripService.me.reserveLodging($legID; This._id("Accommodation"; $accommodation); $beds))

Function _ride($legID : Integer; $vehicle : Text; $seats : Integer)
	This._ok(cs.TripService.me.reserveTransport($legID; This._id("Vehicle"; $vehicle); $seats))

Function _permitApply($tripID : Integer; $permitCode : Text; $applied : Date; $granted : Date)
	var $id : Integer:=This._tripPermitID($tripID; $permitCode)
	cs.Clock.me.pretend($applied)
	This._ok(cs.PermitService.me.apply($id; $applied))
	cs.Clock.me.pretend($granted)
	This._ok(cs.PermitService.me.grant($id; $granted))

Function _issueEquipment($tripID : Integer; $code : Text; $qty : Real)
	This._ok(cs.EquipmentService.me.issue($tripID; This._id("Equipment"; $code); $qty))

Function _giveBack($tripID : Integer; $code : Text; $qty : Real)
	This._ok(cs.EquipmentService.me.giveBack($tripID; This._id("Equipment"; $code); $qty))

// ----------------------------------------------------------------- reference data

Function _travellers()
	var $names : Collection:=[["Anna Lind"; "SE"]; ["Marco Vitale"; "IT"]; ["Julia Brandt"; "DE"]; ["Lucas Moreau"; "FR"]; ["Emma Clarke"; "GB"]; ["Sofia Costa"; "PT"]; ["Noah Becker"; "AT"]; ["Yuki Mori"; "JP"]; ["Ida Sørensen"; "DK"]; ["Pedro Silva"; "BR"]; ["Léa Dubois"; "FR"]; ["Ahmed Haddad"; "MA"]; ["Chloé Martin"; "BE"]; ["Olivia Brown"; "US"]; ["Mateo Fernández"; "ES"]; ["Hanna Koch"; "CH"]; ["Oskar Nilsen"; "NO"]; ["Lena Hoffmann"; "DE"]; ["Tim van Dijk"; "NL"]; ["Sara Rahimi"; "SE"]; ["Kenji Sato"; "JP"]; ["Mia Johansson"; "FI"]; ["Luca Ferrari"; "IT"]; ["Grace Wilson"; "NZ"]; ["Daniel Kim"; "KR"]; ["Clara Nunes"; "BR"]; ["Felix Wagner"; "AT"]]
	var $i : Integer
	var $row : Collection
	For ($i; 1; $names.length)
		$row:=$names[$i-1]
		cs.Db.me.create("Traveller"; {code: "TRV-"+String($i; "000"); name: $row[0]; nationality: $row[1]; birthDate: !1968-01-01!+($i*911); passportNumber: "P"+String(4800000+($i*7919)); passportExpiresOn: (($i=26) ? !2027-05-01! : (($i%5=0) ? !2028-08-15! : !2030-03-31!)); email: "traveller"+String($i; "000")+"@example.org"; emergencyContact: "Emergency contact of "+$row[0]; medicalNotes: (($i%7=0) ? "Asthma; carries an inhaler" : ""); dietary: (($i%4=0) ? "Vegetarian" : "")})
	End for

Function _equipment()
	var $items : Collection:=[]
	$items.push({code: "EQP-KAY"; name: "Sea kayak, double"; category: "Paddling"; reorderLevel: 2; unitValue: 1800; receipt: 5})
	$items.push({code: "EQP-DRY"; name: "Dry bag, 60 litres"; category: "Paddling"; reorderLevel: 10; unitValue: 45; receipt: 30})
	$items.push({code: "EQP-DSU"; name: "Drysuit"; category: "Paddling"; reorderLevel: 4; unitValue: 420; receipt: 10})
	$items.push({code: "EQP-TNT"; name: "Four-season tent"; category: "Camping"; reorderLevel: 4; unitValue: 520; receipt: 12})
	$items.push({code: "EQP-SLP"; name: "Sleeping bag, minus 20 degrees"; category: "Camping"; reorderLevel: 6; unitValue: 260; receipt: 16})
	$items.push({code: "EQP-CRP"; name: "Crampons, pair"; category: "Glacier"; reorderLevel: 4; unitValue: 190; receipt: 8})
	$items.push({code: "EQP-AXE"; name: "Ice axe"; category: "Glacier"; reorderLevel: 4; unitValue: 130; receipt: 8})
	$items.push({code: "EQP-HLM"; name: "Climbing helmet"; category: "Climbing"; reorderLevel: 6; unitValue: 85; receipt: 12})
	$items.push({code: "EQP-HAR"; name: "Climbing harness"; category: "Climbing"; reorderLevel: 6; unitValue: 95; receipt: 12})
	$items.push({code: "EQP-FAK"; name: "Expedition first-aid kit"; category: "Safety"; reorderLevel: 3; unitValue: 240; receipt: 4})
	$items.push({code: "EQP-SAT"; name: "Satellite messenger"; category: "Safety"; reorderLevel: 2; unitValue: 380; receipt: 3})
	var $it : Object
	var $e : 4D.Entity
	For each ($it; $items)
		$e:=cs.Db.me.create("Equipment"; {code: $it.code; name: $it.name; category: $it.category; reorderLevel: $it.reorderLevel; unitValue: $it.unitValue})
		This._ok(cs.EquipmentService.me.receive($e.ID; $it.receipt))
	End for each

Function _destinations()
	var $rows : Collection:=[]
	$rows.push({code: "DOL"; name: "Dolomites"; countryCode: "IT"; region: "Veneto and Trentino"; altitude: 3225; hazard: "Rockfall on exposed ridges; snow lingers into June"; query: "Cortina d'Ampezzo, Italy"})
	$rows.push({code: "VAT"; name: "Vatnajökull"; countryCode: "IS"; region: "South-east Iceland"; altitude: 2110; hazard: "Crevasses and whiteout; the weather changes within hours"; query: "Skaftafell, Iceland"})
	$rows.push({code: "LOF"; name: "Lofoten"; countryCode: "NO"; region: "Nordland"; altitude: 1161; hazard: "Open-sea crossings and short winter days"; query: "Svolvær, Norway"})
	$rows.push({code: "TOR"; name: "Torres del Paine"; countryCode: "CL"; region: "Magallanes"; altitude: 3050; hazard: "Katabatic winds above 60 km/h"; query: "Puerto Natales, Chile"})
	$rows.push({code: "ANN"; name: "Annapurna"; countryCode: "NP"; region: "Gandaki Province"; altitude: 4130; hazard: "Altitude and avalanche terrain; acclimatisation is essential"; query: "Pokhara, Nepal"})
	$rows.push({code: "ATL"; name: "High Atlas"; countryCode: "MA"; region: "Marrakech-Safi"; altitude: 4167; hazard: "Heat in the valleys; flash floods after storms"; query: "Imlil, Morocco"})
	var $row : Object
	var $parsed : Collection
	var $place : Object
	For each ($row; $rows)
		$parsed:=cs.GeoAPI.me.parse(This._fixture("nominatim-"+$row.code))
		cs.Db.me.require($parsed.length>0; "No recorded place for "+$row.query+".")
		$place:=$parsed[0]
		cs.GeoAPI.me.remember($row.query; $place)
		cs.Db.me.create("Destination"; {code: $row.code; name: $row.name; countryCode: $row.countryCode; region: $row.region; latitude: $place.latitude; longitude: $place.longitude; altitude: $row.altitude; hazard: $row.hazard; geoSource: "OpenStreetMap Nominatim, recorded 2026-12-27: "+$row.query; geocodedAt: "2026-12-27"})
	End for each

Function _climate()
	var $d : 4D.Entity
	var $months : Collection
	For each ($d; ds.Destination.all())
		$months:=cs.WeatherAPI.me.climate(cs.WeatherAPI.me.parseDaily(This._fixture("archive-"+$d.code)))
		This._ok(cs.WeatherAPI.me.store($d.ID; $months; "Open-Meteo historical archive, 2021 to 2025, recorded 2026-12-27"; "2026-12-27"))
	End for each

Function _holidays()
	var $c : Text
	var $y : Integer
	For each ($c; ["IT"; "IS"; "NO"; "CL"; "MA"])
		For ($y; 2026; 2027)
			This._ok(cs.HolidayAPI.me.store(This._fixture("nager-"+$c+"-"+String($y)); $c; "Nager.Date, recorded 2026-12-27"; "2026-12-27"))
		End for
	End for each

Function _suppliers()
	var $rows : Collection:=[]
	$rows.push({code: "SUP-DOL-HOSP"; name: "Ampezzo Mountain Hospitality"; kind: "accommodation"; city: "Cortina d'Ampezzo"; countryCode: "IT"; contactName: "Chiara Bellini"; email: "bookings@ampezzo-hospitality.example"; rating: 4.6})
	$rows.push({code: "SUP-DOL-HUT"; name: "Alpine Huts Association"; kind: "accommodation"; city: "Cortina d'Ampezzo"; countryCode: "IT"; contactName: "Matteo Zanon"; email: "huts@alpine-huts.example"; rating: 4.4})
	$rows.push({code: "SUP-ISL-GST"; name: "Glacier Edge Services"; kind: "accommodation"; city: "Skaftafell"; countryCode: "IS"; contactName: "Hildur Jónsdóttir"; email: "stay@glacier-edge.example"; rating: 4.7})
	$rows.push({code: "SUP-NOR-ROR"; name: "Lofoten Rorbuer Company"; kind: "accommodation"; city: "Svolvær"; countryCode: "NO"; contactName: "Kari Olsen"; email: "post@lofoten-rorbuer.example"; rating: 4.5})
	$rows.push({code: "SUP-PAT-LDG"; name: "Patagonia Lodge Group"; kind: "accommodation"; city: "Puerto Natales"; countryCode: "CL"; contactName: "Javiera Soto"; email: "reservas@patagonia-lodge.example"; rating: 4.3})
	$rows.push({code: "SUP-NEP-LOG"; name: "Himalaya Trek Logistics"; kind: "accommodation"; city: "Pokhara"; countryCode: "NP"; contactName: "Pemba Sherpa"; email: "ops@himalaya-logistics.example"; rating: 4.2})
	$rows.push({code: "SUP-MAR-TRN"; name: "Atlas Mountain Transfers"; kind: "transport"; city: "Imlil"; countryCode: "MA"; contactName: "Youssef Amrani"; email: "dispatch@atlas-transfers.example"; rating: 4.1})
	$rows.push({code: "SUP-GEAR"; name: "Summit Equipment Rental"; kind: "equipment"; city: "Innsbruck"; countryCode: "AT"; contactName: "Lukas Gruber"; email: "stock@summit-rental.example"; rating: 4.8})
	var $r : Object
	For each ($r; $rows)
		cs.Db.me.create("Supplier"; $r)
	End for each

Function _fleet()
	var $dol : Integer:=This._id("Destination"; "DOL")
	cs.Db.me.create("Accommodation"; {code: "ACC-DOL-HOT"; name: "Hotel Tofana Valley"; supplierID: This._id("Supplier"; "SUP-DOL-HOSP"); destinationID: $dol; beds: 14; pricePerBedNight: 95})
	cs.Db.me.create("Accommodation"; {code: "ACC-DOL-HUT"; name: "Lagazuoi Ridge Hut"; supplierID: This._id("Supplier"; "SUP-DOL-HUT"); destinationID: $dol; beds: 24; pricePerBedNight: 60})
	cs.Db.me.create("Accommodation"; {code: "ACC-ISL-GST"; name: "Glacier Edge Guesthouse"; supplierID: This._id("Supplier"; "SUP-ISL-GST"); destinationID: This._id("Destination"; "VAT"); beds: 10; pricePerBedNight: 110})
	cs.Db.me.create("Accommodation"; {code: "ACC-ISL-CMP"; name: "Glacier Base Camp Bunkhouse"; supplierID: This._id("Supplier"; "SUP-ISL-GST"); destinationID: This._id("Destination"; "VAT"); beds: 20; pricePerBedNight: 35})
	cs.Db.me.create("Accommodation"; {code: "ACC-NOR-ROR"; name: "Svolvær Rorbuer"; supplierID: This._id("Supplier"; "SUP-NOR-ROR"); destinationID: This._id("Destination"; "LOF"); beds: 12; pricePerBedNight: 120})
	cs.Db.me.create("Accommodation"; {code: "ACC-PAT-LDG"; name: "Patagonia Lodge"; supplierID: This._id("Supplier"; "SUP-PAT-LDG"); destinationID: This._id("Destination"; "TOR"); beds: 16; pricePerBedNight: 140})
	cs.Db.me.create("Accommodation"; {code: "ACC-PAT-CMP"; name: "Torres Base Refuge"; supplierID: This._id("Supplier"; "SUP-PAT-LDG"); destinationID: This._id("Destination"; "TOR"); beds: 30; pricePerBedNight: 55})
	cs.Db.me.create("Accommodation"; {code: "ACC-NEP-INN"; name: "Pokhara Lakeside Inn"; supplierID: This._id("Supplier"; "SUP-NEP-LOG"); destinationID: This._id("Destination"; "ANN"); beds: 20; pricePerBedNight: 45})
	cs.Db.me.create("Accommodation"; {code: "ACC-NEP-TEA"; name: "Base Camp Tea House"; supplierID: This._id("Supplier"; "SUP-NEP-LOG"); destinationID: This._id("Destination"; "ANN"); beds: 40; pricePerBedNight: 25})
	cs.Db.me.create("Accommodation"; {code: "ACC-MAR-GTE"; name: "Imlil Mountain Gîte"; supplierID: This._id("Supplier"; "SUP-MAR-TRN"); destinationID: This._id("Destination"; "ATL"); beds: 14; pricePerBedNight: 50})
	cs.Db.me.create("Vehicle"; {code: "VEH-DOL-BUS"; name: "Dolomites shuttle bus"; supplierID: This._id("Supplier"; "SUP-DOL-HOSP"); destinationID: $dol; mode: "bus"; seats: 16; pricePerSeat: 35})
	cs.Db.me.create("Vehicle"; {code: "VEH-VAT-JEEP"; name: "Glacier 4x4 transfer"; supplierID: This._id("Supplier"; "SUP-ISL-GST"); destinationID: This._id("Destination"; "VAT"); mode: "4x4"; seats: 12; pricePerSeat: 70})
	cs.Db.me.create("Vehicle"; {code: "VEH-LOF-BOAT"; name: "Lofoten fast boat"; supplierID: This._id("Supplier"; "SUP-NOR-ROR"); destinationID: This._id("Destination"; "LOF"); mode: "boat"; seats: 40; pricePerSeat: 60})
	cs.Db.me.create("Vehicle"; {code: "VEH-TOR-VAN"; name: "Puerto Natales minibus"; supplierID: This._id("Supplier"; "SUP-PAT-LDG"); destinationID: This._id("Destination"; "TOR"); mode: "minibus"; seats: 12; pricePerSeat: 45})
	cs.Db.me.create("Vehicle"; {code: "VEH-ANN-JEEP"; name: "Pokhara 4x4 transfer"; supplierID: This._id("Supplier"; "SUP-NEP-LOG"); destinationID: This._id("Destination"; "ANN"); mode: "4x4"; seats: 8; pricePerSeat: 30})
	cs.Db.me.create("Vehicle"; {code: "VEH-ATL-VAN"; name: "Imlil mule and van transfer"; supplierID: This._id("Supplier"; "SUP-MAR-TRN"); destinationID: This._id("Destination"; "ATL"); mode: "van"; seats: 9; pricePerSeat: 25})

Function _guides()
	var $rows : Collection:=[]
	$rows.push({code: "GDE-ROS"; name: "Elena Rossi"; role: "lead"; maxGroup: 6; firstAidUntil: !2028-03-31!; dayRate: 380; languages: "Italian, English"; active: True})
	$rows.push({code: "GDE-NOV"; name: "Tomas Novak"; role: "lead"; maxGroup: 6; firstAidUntil: !2027-09-30!; dayRate: 360; languages: "Czech, English, German"; active: True})
	$rows.push({code: "GDE-VIR"; name: "Aino Virtanen"; role: "assistant"; maxGroup: 4; firstAidUntil: !2027-01-31!; dayRate: 240; languages: "Finnish, English"; active: True})
	$rows.push({code: "GDE-ALV"; name: "Ruben Alvarez"; role: "lead"; maxGroup: 6; firstAidUntil: !2028-06-30!; dayRate: 370; languages: "Spanish, English, Portuguese"; active: True})
	$rows.push({code: "GDE-TAN"; name: "Hiro Tanaka"; role: "assistant"; maxGroup: 4; firstAidUntil: !2027-12-31!; dayRate: 250; languages: "Japanese, English"; active: False})
	$rows.push({code: "GDE-BER"; name: "Amina Berrada"; role: "lead"; maxGroup: 6; firstAidUntil: !2027-05-31!; dayRate: 350; languages: "Arabic, French, English"; active: True})
	$rows.push({code: "GDE-HAL"; name: "Sven Halvorsen"; role: "lead"; maxGroup: 6; firstAidUntil: !2028-01-31!; dayRate: 340; languages: "Norwegian, English"; active: True})
	$rows.push({code: "GDE-SHR"; name: "Priya Shrestha"; role: "lead"; maxGroup: 6; firstAidUntil: !2027-10-31!; dayRate: 300; languages: "Nepali, English, Hindi"; active: True})
	var $r : Object
	For each ($r; $rows)
		cs.Db.me.create("Guide"; $r)
	End for each

Function _permits()
	var $rows : Collection:=[]
	$rows.push({code: "PRM-DOL-ACC"; destination: "DOL"; name: "Protected-area access"; issuer: "Park authority"; cost: 40; leadDays: 10; validDays: 365})
	$rows.push({code: "PRM-VAT-GLC"; destination: "VAT"; name: "Glacier guiding licence"; issuer: "Park administration"; cost: 0; leadDays: 5; validDays: 365})
	$rows.push({code: "PRM-VAT-REG"; destination: "VAT"; name: "Glacier travel registration"; issuer: "Search and rescue"; cost: 0; leadDays: 2; validDays: 365})
	$rows.push({code: "PRM-LOF-LND"; destination: "LOF"; name: "Coastal landing permit"; issuer: "Municipality"; cost: 25; leadDays: 7; validDays: 365})
	$rows.push({code: "PRM-TOR-PRK"; destination: "TOR"; name: "National park entry"; issuer: "National park authority"; cost: 60; leadDays: 10; validDays: 180})
	$rows.push({code: "PRM-ANN-CON"; destination: "ANN"; name: "Conservation area permit"; issuer: "National parks department"; cost: 30; leadDays: 20; validDays: 60})
	$rows.push({code: "PRM-ANN-TRK"; destination: "ANN"; name: "Trekking registration"; issuer: "Tourism department"; cost: 20; leadDays: 15; validDays: 60})
	$rows.push({code: "PRM-ATL-REF"; destination: "ATL"; name: "Refuge access permit"; issuer: "Regional tourism office"; cost: 25; leadDays: 5; validDays: 180})
	var $r : Object
	For each ($r; $rows)
		cs.Db.me.create("Permit"; {code: $r.code; destinationID: This._id("Destination"; $r.destination); name: $r.name; issuer: $r.issuer; cost: $r.cost; leadDays: $r.leadDays; validDays: $r.validDays})
	End for each

// ----------------------------------------------------------------- trips, in the order the story unfolds

// Confirmed for June 2027; permits granted, guides allocated, every night and transfer reserved.
Function _tripDolomites()
	var $t : Integer:=This._newTrip({name: "Dolomites Ridge Traverse"; destination: "DOL"; startOn: !2027-06-19!; endOn: !2027-06-26!; min: 4; max: 10; price: 2450; difficulty: "Moderate"; created: !2026-10-05!})
	This._leg($t; "DOL"; !2027-06-19!; 2; "Acclimatisation hike to Lagazuoi"; 14)
	This._leg($t; "DOL"; !2027-06-21!; 3; "Ridge traverse with via ferrata"; 38)
	This._leg($t; "DOL"; !2027-06-24!; 2; "Descent and return to the valley"; 19)
	cs.Clock.me.pretend(!2026-10-12!)
	This._ok(cs.TripService.me.openSales($t))
	This._guide($t; "GDE-ROS"; "lead")
	This._guide($t; "GDE-NOV"; "assistant")
	This._permitApply($t; "PRM-DOL-ACC"; !2026-10-20!; !2026-11-20!)
	cs.Clock.me.pretend(!2026-10-15!)
	This._book($t; "TRV-001"; 500; "DEP-001")
	This._book($t; "TRV-002"; 500; "DEP-002")
	This._book($t; "TRV-003"; 500; "DEP-003")
	This._book($t; "TRV-004"; 500; "DEP-004")
	This._book($t; "TRV-005"; 500; "DEP-005")
	This._book($t; "TRV-006"; 500; "DEP-006")
	cs.Clock.me.pretend(!2027-03-01!)
	This._pay(This._bookingOf($t; "TRV-001"); 1950; "BAL-001")
	This._pay(This._bookingOf($t; "TRV-002"); 1950; "BAL-002")
	This._pay(This._bookingOf($t; "TRV-003"); 1950; "BAL-003")
	This._pay(This._bookingOf($t; "TRV-004"); 1950; "BAL-004")
	cs.Clock.me.pretend(!2026-12-01!)
	This._stay(This._legID($t; 1); "ACC-DOL-HOT"; 6)
	This._stay(This._legID($t; 2); "ACC-DOL-HUT"; 6)
	This._stay(This._legID($t; 3); "ACC-DOL-HOT"; 6)
	This._ride(This._legID($t; 3); "VEH-DOL-BUS"; 6)
	This._ok(cs.TripService.me.confirm($t))
	This._ok(cs.RiskService.me.issue($t))

// Open for sale; the authority is still deciding on one permit, the other is not yet applied for, and no lead guide is allocated.
Function _tripIceland()
	var $t : Integer:=This._newTrip({name: "Vatnajökull Glacier Crossing"; destination: "VAT"; startOn: !2027-03-20!; endOn: !2027-03-27!; min: 4; max: 8; price: 2980; difficulty: "Demanding"; created: !2026-09-14!})
	This._leg($t; "VAT"; !2027-03-20!; 3; "Base camp and crampon training"; 6)
	This._leg($t; "VAT"; !2027-03-23!; 4; "Glacier crossing"; 22)
	cs.Clock.me.pretend(!2026-10-01!)
	This._ok(cs.TripService.me.openSales($t))
	cs.Clock.me.pretend(!2026-10-10!)
	This._guide($t; "GDE-NOV"; "assistant")
	This._book($t; "TRV-007"; 600; "DEP-007")
	This._book($t; "TRV-008"; 600; "DEP-008")
	This._book($t; "TRV-009"; 600; "DEP-009")
	cs.Clock.me.pretend(!2026-12-02!)
	This._ok(cs.PermitService.me.apply(This._tripPermitID($t; "PRM-VAT-GLC"); !2026-12-02!))
	This._stay(This._legID($t; 1); "ACC-ISL-GST"; 4)
	This._stay(This._legID($t; 2); "ACC-ISL-CMP"; 4)
	This._ride(This._legID($t; 2); "VEH-VAT-JEEP"; 4)
	cs.Clock.me.pretend(!2026-12-05!)
	This._ok(cs.RiskService.me.issue($t))

// Running now: confirmed in November, equipment out, the lead guide on the coast.
Function _tripLofoten()
	var $t : Integer:=This._newTrip({name: "Lofoten Sea Kayak Week"; destination: "LOF"; startOn: !2026-12-10!; endOn: !2026-12-17!; min: 3; max: 8; price: 1890; difficulty: "Moderate"; created: !2026-07-20!})
	This._leg($t; "LOF"; !2026-12-10!; 3; "Kayak training along the Svolvær coast"; 12)
	This._leg($t; "LOF"; !2026-12-13!; 4; "Island crossing and return"; 41)
	cs.Clock.me.pretend(!2026-08-01!)
	This._ok(cs.TripService.me.openSales($t))
	cs.Clock.me.pretend(!2026-08-05!)
	This._guide($t; "GDE-HAL"; "lead")
	This._book($t; "TRV-010"; 1890; "PAY-010")
	This._book($t; "TRV-011"; 1890; "PAY-011")
	This._book($t; "TRV-012"; 1000; "DEP-012")
	This._book($t; "TRV-013"; 1890; "PAY-013")
	This._book($t; "TRV-014"; 1890; "PAY-014")
	This._book($t; "TRV-015"; 1890; "PAY-015")
	This._pay(This._bookingOf($t; "TRV-012"); 890; "BAL-012")
	cs.Clock.me.pretend(!2026-11-01!)
	This._permitApply($t; "PRM-LOF-LND"; !2026-11-02!; !2026-11-10!)
	cs.Clock.me.pretend(!2026-11-15!)
	This._stay(This._legID($t; 1); "ACC-NOR-ROR"; 6)
	This._stay(This._legID($t; 2); "ACC-NOR-ROR"; 6)
	This._ride(This._legID($t; 2); "VEH-LOF-BOAT"; 6)
	This._ok(cs.TripService.me.confirm($t))
	cs.Clock.me.pretend(!2026-12-08!)
	This._issueEquipment($t; "EQP-KAY"; 4)
	This._issueEquipment($t; "EQP-DSU"; 6)
	This._issueEquipment($t; "EQP-DRY"; 12)
	This._issueEquipment($t; "EQP-FAK"; 1)
	cs.Clock.me.pretend(!2026-12-09!)
	This._ok(cs.RiskService.me.issue($t))
	cs.Clock.me.pretend(!2026-12-10!)
	This._ok(cs.TripService.me.startTrip($t))

// Completed in November: every item returned before the trip closed.
Function _tripTorres()
	var $t : Integer:=This._newTrip({name: "Torres del Paine Circuit"; destination: "TOR"; startOn: !2026-11-01!; endOn: !2026-11-12!; min: 4; max: 10; price: 3150; difficulty: "Demanding"; created: !2026-05-10!})
	This._leg($t; "TOR"; !2026-11-01!; 4; "Western valley"; 36)
	This._leg($t; "TOR"; !2026-11-05!; 3; "French valley"; 29)
	This._leg($t; "TOR"; !2026-11-08!; 4; "Circuit and return"; 44)
	cs.Clock.me.pretend(!2026-06-01!)
	This._ok(cs.TripService.me.openSales($t))
	This._guide($t; "GDE-ALV"; "lead")
	This._guide($t; "GDE-BER"; "assistant")
	cs.Clock.me.pretend(!2026-06-10!)
	var $i : Integer
	For ($i; 16; 23)
		This._book($t; "TRV-"+String($i; "000"); 0; "")
	End for
	This._permitApply($t; "PRM-TOR-PRK"; !2026-08-20!; !2026-09-15!)
	cs.Clock.me.pretend(!2026-10-15!)
	For ($i; 16; 23)
		This._pay(This._bookingOf($t; "TRV-"+String($i; "000")); 3150; "PAY-"+String($i; "000"))
	End for
	cs.Clock.me.pretend(!2026-09-20!)
	This._stay(This._legID($t; 1); "ACC-PAT-LDG"; 8)
	This._stay(This._legID($t; 2); "ACC-PAT-CMP"; 8)
	This._stay(This._legID($t; 3); "ACC-PAT-LDG"; 8)
	This._ride(This._legID($t; 1); "VEH-TOR-VAN"; 8)
	This._ride(This._legID($t; 3); "VEH-TOR-VAN"; 8)
	This._ok(cs.RiskService.me.issue($t))
	This._ok(cs.TripService.me.confirm($t))
	cs.Clock.me.pretend(!2026-10-25!)
	This._issueEquipment($t; "EQP-TNT"; 6)
	This._issueEquipment($t; "EQP-SLP"; 6)
	This._issueEquipment($t; "EQP-FAK"; 1)
	cs.Clock.me.pretend(!2026-11-01!)
	This._ok(cs.TripService.me.startTrip($t))
	cs.Clock.me.pretend(!2026-11-12!)
	This._giveBack($t; "EQP-TNT"; 6)
	This._giveBack($t; "EQP-SLP"; 6)
	This._giveBack($t; "EQP-FAK"; 1)
	This._ok(cs.TripService.me.complete($t))

// Still in planning: itinerary drafted, no sales opened, the permits for Nepal not yet applied for.
Function _tripAnnapurna()
	var $t : Integer:=This._newTrip({name: "Annapurna Base Camp Trek"; destination: "ANN"; startOn: !2027-10-02!; endOn: !2027-10-16!; min: 4; max: 12; price: 1690; difficulty: "Demanding"; created: !2026-11-20!})
	This._leg($t; "ANN"; !2027-10-02!; 2; "Pokhara and permit formalities"; 0)
	This._leg($t; "ANN"; !2027-10-04!; 10; "Trek to Annapurna Base Camp"; 115)
	This._leg($t; "ANN"; !2027-10-14!; 2; "Return to Pokhara"; 60)

// Cancelled: the refuge permit was refused, and the two travellers who had paid were refunded in full.
Function _tripAtlas()
	var $t : Integer:=This._newTrip({name: "High Atlas Trek to Toubkal"; destination: "ATL"; startOn: !2027-04-10!; endOn: !2027-04-16!; min: 4; max: 10; price: 890; difficulty: "Moderate"; created: !2026-06-12!})
	This._leg($t; "ATL"; !2027-04-10!; 3; "Imlil and the valley"; 5)
	This._leg($t; "ATL"; !2027-04-13!; 3; "Toubkal ascent and descent"; 12)
	cs.Clock.me.pretend(!2026-07-01!)
	This._ok(cs.TripService.me.openSales($t))
	This._guide($t; "GDE-BER"; "lead")
	cs.Clock.me.pretend(!2026-07-05!)
	This._book($t; "TRV-024"; 445; "DEP-024")
	This._book($t; "TRV-025"; 445; "DEP-025")
	cs.Clock.me.pretend(!2026-10-01!)
	This._ok(cs.PermitService.me.apply(This._tripPermitID($t; "PRM-ATL-REF"); !2026-10-01!))
	cs.Clock.me.pretend(!2026-10-20!)
	This._ok(cs.PermitService.me.refuse(This._tripPermitID($t; "PRM-ATL-REF"); "Refuge closed for works this season"))
	cs.Clock.me.pretend(!2026-12-01!)
	This._ok(cs.TripService.me.cancel($t; "Refuge access refused; travellers refunded in full"))

Function _bookingOf($tripID : Integer; $traveller : Text) : Integer
	var $b : 4D.Entity:=ds.Booking.query("tripID = :1 and travellerID = :2"; $tripID; This._id("Traveller"; $traveller)).first()
	cs.Db.me.require($b#Null; "No booking for "+$traveller+".")
	return $b.ID
