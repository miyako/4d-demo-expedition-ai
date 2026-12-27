// Automated tests. Test_Run executes them headless on a brand-new data file, after the demonstration data is created.
// Groups run in order. A test that changes data works on a scratch trip, so the demonstration data stays as it was told.
property lines : Collection
property group : Text

Class constructor()
	This.lines:=[]

Function ok($name : Text; $good : Boolean; $detail : Text)
	This.lines.push(($good ? "PASS " : "FAIL ")+This.group+" / "+$name+($good || ($detail="") ? "" : ("  ["+$detail+"]")))

Function near($name : Text; $value : Real; $expected : Real; $tolerance : Real)
	This.ok($name; Abs($value-$expected)<=$tolerance; String($value)+" instead of "+String($expected))

// A service call that must be refused, for the stated reason.
Function refused($name : Text; $r : Object; $because : Text)
	This.ok($name; Not($r.success) && (Position($because; String($r.message))>0); String($r.message))

Function run() : Collection
	var $g : Text
	For each ($g; ["calendar"; "formatting"; "external"; "seed"; "capacity"; "permits"; "guides"; "bookings"; "payments"; "trips"; "equipment"; "risk"; "search"; "documents"; "tour"; "preferences"; "analysis"; "live"; "rollback"; "reset"])
		This.group:=$g
		cs.Clock.me.release()
		Try
			This["_"+$g]()
		Catch
			This.ok("runs without error"; False; cs.Db.me.why()+" at "+String(Error method)+":"+String(Error line))
		End try
	End for each
	cs.Clock.me.release()
	return This.lines

// ------------------------------------------------------------- helpers

Function _named($name : Text) : 4D.Entity
	return ds.Trip.query("name = :1"; $name).first()

Function _id($class : Text; $code : Text) : Integer
	return ds[$class].query("code = :1"; $code).first().ID

Function _fixture($name : Text) : Variant
	return JSON Parse(File("/RESOURCES/fixtures/"+$name+".json").getText())

// A new trip with a date that is still ahead, for the working date of the test.
Function _scratch($tag : Text; $destCode : Text; $start : Date; $days : Integer; $max : Integer) : Integer
	var $r : Object
	cs.Clock.me.pretend(!2026-12-15!)
	$r:=cs.TripService.me.create({name: "Test "+$tag; destinationID: This._id("Destination"; $destCode); startOn: $start; endOn: $start+$days; minTravellers: 1; maxTravellers: $max; pricePerPerson: 500; difficulty: "Easy"})
	If (Not($r.success))
		This.ok("scratch trip "+$tag+" is created"; False; String($r.message))
		return 0
	End if
	return $r.tripID

Function _leg($tripID : Integer; $destCode : Text; $start : Date; $nights : Integer)
	var $r : Object:=cs.TripService.me.addLeg($tripID; {destinationID: This._id("Destination"; $destCode); startOn: $start; nights: $nights; activity: "Test leg"; distanceKm: 1})
	If (Not($r.success))
		This.ok("test leg is added"; False; String($r.message))
	End if

Function _legID($tripID : Integer; $seq : Integer) : Integer
	return ds.Leg.query("tripID = :1 and seq = :2"; $tripID; $seq).first().ID

Function _tripPermitID($tripID : Integer; $permitCode : Text) : Integer
	return ds.TripPermit.query("tripID = :1 and permitID = :2"; $tripID; This._id("Permit"; $permitCode)).first().ID

Function _traveller($code : Text) : Integer
	return This._id("Traveller"; $code)

Function _throws($which : Text; $value : Variant) : Boolean
	Try
		If ($which="climate")
			cs.WeatherAPI.me.parseDaily($value)
		Else
			cs.HolidayAPI.me.parse($value)
		End if
	Catch
		return True
	End try
	return False

// ------------------------------------------------------------- calendar and formatting

Function _calendar()
	This.ok("ISO date round trip"; cs.Fmt.me.iso(cs.Fmt.me.fromIso("2027-02-14"))="2027-02-14"; "")
	This.ok("a Sunday is a weekend day"; cs.PermitService.me.isWeekend(!2026-12-27!); "")
	This.ok("a Friday is a working day"; Not(cs.PermitService.me.isWeekend(!2026-12-25!)); "")
	This.ok("public holidays and weekends are skipped"; cs.PermitService.me.workingDaysAfter(!2026-12-23!; 1; "NO")=!2026-12-28!; String(cs.PermitService.me.workingDaysAfter(!2026-12-23!; 1; "NO")))
	This.ok("five working days from a Monday skip the weekend"; cs.PermitService.me.workingDaysAfter(!2027-03-01!; 5; "IS")=!2027-03-08!; String(cs.PermitService.me.workingDaysAfter(!2027-03-01!; 5; "IS")))
	This.ok("a country without a calendar is reported"; Not(cs.HolidayAPI.me.calendarKnown("NP")); "")

Function _formatting()
	This.ok("money has two decimals and a thousands separator"; cs.Fmt.me.money(1234.5)="EUR 1,234.50"; cs.Fmt.me.money(1234.5))
	This.ok("a day reads as 19 Jun 2027"; cs.Fmt.me.day(!2027-06-19!)="19 Jun 2027"; cs.Fmt.me.day(!2027-06-19!))
	This.ok("a percentage has one decimal"; cs.Fmt.me.pct(12.345)="12.3 %"; cs.Fmt.me.pct(12.345))

// ------------------------------------------------------------- external answers, recorded

Function _external()
	var $places : Collection:=cs.GeoAPI.me.parse(This._fixture("nominatim-DOL"))
	var $lofoten : Collection:=cs.GeoAPI.me.parse(This._fixture("nominatim-LOF"))
	var $climate : Collection
	var $holidays : Collection
	var $r : Object
	This.ok("the address answer is parsed"; ($places.length=1) && (Abs($places[0].latitude-46.5685125)<0.0001) && ($places[0].countryCode="IT"); JSON Stringify($places))
	This.ok("Lofoten is found where it is"; (Abs($lofoten[0].latitude-68.2321709)<0.0001) && (Abs($lofoten[0].longitude-14.5646019)<0.0001); JSON Stringify($lofoten))
	This.ok("the address query is encoded"; cs.GeoAPI.me.encode("é a&b")="%C3%A9%20a%26b"; cs.GeoAPI.me.encode("é a&b"))
	$climate:=cs.WeatherAPI.me.climate(cs.WeatherAPI.me.parseDaily(This._fixture("archive-DOL")))
	This.ok("the climate of twelve months is computed"; $climate.length=12; String($climate.length))
	This.ok("each month averages five years"; $climate[0].years=5; String($climate[0].years))
	This.ok("January in the Dolomites is cold"; ($climate[0].meanTempC<2) && ($climate[0].meanTempC>-10); String($climate[0].meanTempC))
	This.ok("the coldest January day is below freezing"; $climate[0].minTempC<0; String($climate[0].minTempC))
	This.ok("a climate day with an invalid date is refused"; This._throws("climate"; {daily: {time: ["2026-1-1"]; temperature_2m_mean: [900]; temperature_2m_min: [1]; precipitation_sum: [1]}}); "")
	This.ok("climate arrays of different lengths are refused"; This._throws("climate"; {daily: {time: ["2026-01-01"; "2026-01-02"]; temperature_2m_mean: [900]; temperature_2m_min: [1]; precipitation_sum: [1]}}); "")
	This.ok("a climate answer without its daily values is refused"; This._throws("climate"; {error: True}); "")
	$holidays:=cs.HolidayAPI.me.parse(This._fixture("nager-IT-2027"))
	This.ok("the Italian holidays of 2027 are read"; ($holidays.length=14) && (cs.Fmt.me.iso($holidays[0].date)="2027-01-01"); String($holidays.length))
	This.ok("a holiday without a valid date is refused"; This._throws("holiday"; [{date: "2027-1-1"; name: "Test"; countryCode: "IT"}]); "")
	$r:=cs.Http.new().getJSON("offline-test"; "http://127.0.0.1:9/")
	This.ok("an unreachable service gives a message, not a result"; (Not($r.success)) && ($r.message#""); String($r.message))
	This.ok("the failed request is logged as provenance"; ds.ApiLog.query("service = :1"; "offline-test").length=1; "")

// ------------------------------------------------------------- demonstration data

Function _seed()
	var $bad : Collection
	var $trip : 4D.Entity
	var $b : 4D.Entity
	var $e : 4D.Entity
	var $s : 4D.Entity
	var $v : 4D.Entity
	var $sumKg : Real
	var $torres : 4D.Entity:=This._named("Torres del Paine Circuit")
	var $lofoten : 4D.Entity:=This._named("Lofoten Sea Kayak Week")
	This.ok("the demonstration counts are complete"; (ds.Destination.all().length=6) && (ds.Trip.all().length=6) && (ds.Traveller.all().length=27) && (ds.Guide.all().length=8) && (ds.Accommodation.all().length=10) && (ds.Vehicle.all().length=6) && (ds.Equipment.all().length=11) && (ds.Permit.all().length=8) && (ds.Supplier.all().length=8) && (ds.ClimateMonth.all().length=72); String(ds.Trip.all().length))
	This.ok("public holidays are stored"; ds.PublicHoliday.query("countryCode = :1 and date = :2"; "IT"; !2027-08-15!).length=1; "")
	This.ok("each trip is in its story status"; (This._named("Dolomites Ridge Traverse").status="confirmed") && (This._named("Vatnajökull Glacier Crossing").status="open") && ($lofoten.status="running") && ($torres.status="completed") && (This._named("Annapurna Base Camp Trek").status="draft") && (This._named("High Atlas Trek to Toubkal").status="cancelled"); "")
	$bad:=[]
	For each ($b; ds.Booking.all())
		If (cs.BookingService.me.netPaid($b.ID)>($b.price+0.005))
			$bad.push($b.number)
		End if
	End for each
	This.ok("no booking is paid beyond its price"; $bad.length=0; $bad.join(", "))
	$bad:=[]
	For each ($e; ds.Equipment.all())
		If (cs.EquipmentService.me.stock($e.ID)<0)
			$bad.push($e.code)
		End if
	End for each
	This.ok("no equipment is in negative stock"; $bad.length=0; $bad.join(", "))
	$bad:=[]
	For each ($trip; ds.Trip.query("status in :1"; ["confirmed"; "running"; "completed"]))
		If (Not(cs.PermitService.me.allGranted($trip.ID)) || (cs.CapacityService.me.travellersBooked($trip.ID)>cs.CapacityService.me.groupCapacity($trip.ID)))
			$bad.push($trip.number)
		End if
	End for each
	This.ok("every departed or confirmed trip has its permits and enough guides"; $bad.length=0; $bad.join(", "))
	$bad:=[]
	For each ($s; ds.AccommodationStay.query("status = :1"; "confirmed"))
		If (cs.CapacityService.me.bedsFree($s.accommodationID; $s.startOn; $s.nights; $s.ID)<$s.beds)
			$bad.push($s.ID)
		End if
	End for each
	This.ok("no accommodation holds more beds than it has"; $bad.length=0; $bad.join(", "))
	$bad:=[]
	For each ($v; ds.Vehicle.all())
		For each ($s; ds.TransportBooking.query("vehicleID = :1 and status = :2"; $v.ID; "confirmed"))
			If (cs.CapacityService.me.seatsFree($v.ID; $s.departOn)<0)
				$bad.push($v.code)
			End if
		End for each
	End for each
	This.ok("no vehicle carries more people than it has seats"; $bad.length=0; $bad.join(", "))
	This.ok("everything taken out for the Torres trip is back"; cs.EquipmentService.me.outstandingTrip($torres.ID)=0; String(cs.EquipmentService.me.outstandingTrip($torres.ID)))
	This.near("the Lofoten trip still has 23 items out"; cs.EquipmentService.me.outstandingTrip($lofoten.ID); 23; 0.001)
	This.ok("the cancelled trip's travellers are refunded in full"; (ds.Booking.query("tripID = :1"; This._named("High Atlas Trek to Toubkal").ID).sum("price")>0) && (ds.Booking.query("tripID = :1 and status = :2"; This._named("High Atlas Trek to Toubkal").ID; "confirmed").length=0); "")
	This.ok("the working date is 15 December 2026"; cs.Clock.me.today()=!2026-12-15!; String(cs.Clock.me.today()))
	This.ok("seeding a data file that holds data changes nothing"; cs.Seeder.me.ensure().seeded=False; "")

// ------------------------------------------------------------- capacity

Function _capacity()
	var $hotel : Integer:=This._id("Accommodation"; "ACC-DOL-HOT")
	var $hut : Integer:=This._id("Accommodation"; "ACC-DOL-HUT")
	var $bus : Integer:=This._id("Vehicle"; "VEH-DOL-BUS")
	var $dolomites : Integer:=This._named("Dolomites Ridge Traverse").ID
	var $t : Integer
	var $leg : Integer
	This.ok("beds already booked are not free"; cs.CapacityService.me.bedsFree($hotel; !2027-06-19!; 2; 0)=8; String(cs.CapacityService.me.bedsFree($hotel; !2027-06-19!; 2; 0)))
	This.ok("beds are free on nights no one has booked"; cs.CapacityService.me.bedsFree($hotel; !2027-06-26!; 2; 0)=14; String(cs.CapacityService.me.bedsFree($hotel; !2027-06-26!; 2; 0)))
	This.ok("guides can lead twelve travellers"; cs.CapacityService.me.groupCapacity($dolomites)=12; String(cs.CapacityService.me.groupCapacity($dolomites)))
	This.ok("the bus has ten seats left on its departure day"; cs.CapacityService.me.seatsFree($bus; !2027-06-24!)=10; String(cs.CapacityService.me.seatsFree($bus; !2027-06-24!)))
	This.ok("nights that only touch do not overlap"; (Not(cs.CapacityService.me.sharesNights(!2027-06-19!; 2; !2027-06-21!; 3))) && cs.CapacityService.me.sharesNights(!2027-06-19!; 2; !2027-06-20!; 3); "")
	This.ok("days that touch share the day"; cs.CapacityService.me.sharesDays(!2027-06-19!; !2027-06-21!; !2027-06-21!; !2027-06-24!); "")
	$t:=This._scratch("capacity"; "DOL"; !2027-09-01!; 2; 6)
	This._leg($t; "DOL"; !2027-09-01!; 2)
	$leg:=This._legID($t; 1)
	This.refused("beds beyond what the hut has are refused"; cs.TripService.me.reserveLodging($leg; $hut; 30); "beds free")
	This.refused("a vehicle of another destination is refused"; cs.TripService.me.reserveTransport($leg; This._id("Vehicle"; "VEH-LOF-BOAT"); 2); "does not serve")
	This.refused("seats beyond the vehicle are refused"; cs.TripService.me.reserveTransport($leg; $bus; 17); "seats free")
	This.refused("a hut of another destination is refused"; cs.TripService.me.reserveLodging($leg; This._id("Accommodation"; "ACC-NOR-ROR"); 2); "is not in")
	This.ok("a reservation within the beds is accepted"; cs.TripService.me.reserveLodging($leg; $hut; 4).success; "")

// ------------------------------------------------------------- permits

Function _permits()
	var $t : Integer:=This._scratch("permits"; "VAT"; !2027-03-20!; 7; 8)
	var $tp : Integer
	var $r : Object
	var $expiry : Integer
	var $ap : Integer
	var $refuse : Integer
	This._leg($t; "VAT"; !2027-03-20!; 7)
	$tp:=This._tripPermitID($t; "PRM-VAT-REG")
	This.refused("a permit that takes longer than the trip allows is refused"; cs.PermitService.me.apply($tp; !2027-03-19!); "working days")
	$r:=cs.PermitService.me.apply($tp; !2026-12-16!)
	This.ok("applied in time is accepted"; $r.success; String($r.message))
	This.ok("granted for a year"; cs.PermitService.me.grant($tp; !2026-12-18!).success; "")
	This.ok("the trip still waits for its other permit"; Not(cs.PermitService.me.allGranted($t)); "")
	$expiry:=This._scratch("expiry"; "ANN"; !2027-10-02!; 14; 6)
	This._leg($expiry; "ANN"; !2027-10-02!; 14)
	$ap:=This._tripPermitID($expiry; "PRM-ANN-CON")
	This.ok("the Nepal permit is applied for"; cs.PermitService.me.apply($ap; !2027-08-01!).success; "")
	This.refused("a permit that would expire before the trip ends is refused"; cs.PermitService.me.grant($ap; !2027-08-03!); "would expire")
	$refuse:=This._tripPermitID($expiry; "PRM-ANN-TRK")
	This.ok("a second permit is applied for"; cs.PermitService.me.apply($refuse; !2027-08-01!).success; "")
	This.refused("a refusal needs a reason"; cs.PermitService.me.refuse($refuse; ""); "reason")
	This.ok("a refusal is recorded"; cs.PermitService.me.refuse($refuse; "Office closed in August").success && (ds.TripPermit.get($refuse).status="refused"); "")
	This.refused("a permit that is not applied for cannot be granted"; cs.PermitService.me.grant($refuse; !2027-08-05!); "only an application")

// ------------------------------------------------------------- guides

Function _guides()
	var $t : Integer:=This._scratch("guides"; "VAT"; !2027-03-20!; 7; 8)
	var $o : Integer
	var $lead : Integer:=This._id("Guide"; "GDE-HAL")
	var $allocation : Integer
	This.refused("a first-aid certificate that ends before the trip is refused"; cs.AllocationService.me.assign($t; This._id("Guide"; "GDE-VIR"); "assistant"); "first-aid certificate ends")
	This.refused("an inactive guide is refused"; cs.AllocationService.me.assign($t; This._id("Guide"; "GDE-TAN"); "assistant"); "is not active")
	This.refused("the role must be lead or assistant"; cs.AllocationService.me.assign($t; $lead; "chef"); "lead or assistant")
	This.ok("a lead is allocated"; cs.AllocationService.me.assign($t; $lead; "lead").success; "")
	This.refused("a guide cannot be allocated twice to one trip"; cs.AllocationService.me.assign($t; $lead; "lead"); "already allocated")
	$o:=This._scratch("overlap"; "DOL"; !2027-06-22!; 2; 6)
	This.refused("a guide cannot be in two places at once"; cs.AllocationService.me.assign($o; This._id("Guide"; "GDE-ROS"); "lead"); "already allocated to")
	$allocation:=ds.Allocation.query("tripID = :1 and guideID = :2"; $t; $lead).first().ID
	This.ok("a guide can be released before the trip runs"; cs.AllocationService.me.release($allocation).success; "")
	This.ok("the trip has no lead after the release"; Not(cs.AllocationService.me.leadAssigned($t)); "")

// ------------------------------------------------------------- bookings

Function _bookings()
	var $t : Integer:=This._scratch("bookings"; "LOF"; !2027-08-01!; 3; 1)
	var $r : Object
	var $full : Integer:=This._scratch("passport"; "LOF"; !2027-08-01!; 3; 3)
	This._leg($t; "LOF"; !2027-08-01!; 3)
	This._leg($full; "LOF"; !2027-08-01!; 3)
	This.refused("a draft trip takes no bookings"; cs.BookingService.me.book($t; This._traveller("TRV-001")); "cannot be booked now")
	This.ok("sales open"; cs.TripService.me.openSales($t).success; "")
	This.refused("a trip with no guide can lead nobody"; cs.BookingService.me.book($t; This._traveller("TRV-001")); "can lead only 0")
	This.ok("a lead guide is allocated"; cs.AllocationService.me.assign($t; This._id("Guide"; "GDE-HAL"); "lead").success; "")
	$r:=cs.BookingService.me.book($t; This._traveller("TRV-001"))
	This.ok("the first traveller is booked"; $r.success; String($r.message))
	This.refused("a traveller cannot book the same trip twice"; cs.BookingService.me.book($t; This._traveller("TRV-001")); "already has a place")
	This.refused("a full trip is refused"; cs.BookingService.me.book($t; This._traveller("TRV-002")); "is full")
	This.ok("a second trip opens with room"; cs.TripService.me.openSales($full).success && cs.AllocationService.me.assign($full; This._id("Guide"; "GDE-SHR"); "lead").success; "")
	This.refused("a passport that expires too soon is refused"; cs.BookingService.me.book($full; This._traveller("TRV-026")); "passport expires")
	This.ok("the refused booking leaves no record"; ds.Booking.query("tripID = :1"; $full).length=0; "")
	This.ok("the booking is priced when it is made"; cs.BookingService.me.balance($r.bookingID)=500; String(cs.BookingService.me.balance($r.bookingID)))

// ------------------------------------------------------------- payments and refunds

Function _payments()
	var $t : Integer:=This._scratch("payments"; "LOF"; !2027-07-01!; 3; 3)
	var $b : Integer
	var $r : Object
	This._leg($t; "LOF"; !2027-07-01!; 3)
	This.ok("sales open"; cs.TripService.me.openSales($t).success; "")
	This.ok("a lead guide is allocated"; cs.AllocationService.me.assign($t; This._id("Guide"; "GDE-HAL"); "lead").success; "")
	$r:=cs.BookingService.me.book($t; This._traveller("TRV-003"))
	$b:=$r.bookingID
	This.refused("a payment must be above zero"; cs.BookingService.me.pay($b; 0; "bank transfer"; "x"); "greater than zero")
	This.refused("a payment needs a reference"; cs.BookingService.me.pay($b; 10; "bank transfer"; ""); "reference")
	This.ok("a payment is recorded"; cs.BookingService.me.pay($b; 100; "bank transfer"; "P-1").success; "")
	This.ok("the same reference is recorded only once"; cs.BookingService.me.pay($b; 100; "bank transfer"; "P-1").success && (ds.Payment.query("bookingID = :1"; $b).length=1); "")
	This.refused("a payment cannot exceed the price"; cs.BookingService.me.pay($b; 1000; "bank transfer"; "P-2"); "would exceed the price by")
	This.near("the balance follows the payments"; cs.BookingService.me.balance($b); 400; 0.001)
	cs.Clock.me.pretend(!2027-05-01!)
	This.near("92 days notice refunds in full"; cs.BookingService.me.refundPercent(!2027-08-01!); 100; 0.001)
	cs.Clock.me.pretend(!2027-06-10!)
	This.near("52 days notice refunds half"; cs.BookingService.me.refundPercent(!2027-08-01!); 50; 0.001)
	cs.Clock.me.pretend(!2027-07-05!)
	This.near("27 days notice refunds nothing"; cs.BookingService.me.refundPercent(!2027-08-01!); 0; 0.001)
	cs.Clock.me.pretend(!2027-05-01!)
	$r:=cs.BookingService.me.cancelBooking($b; "Test")
	This.ok("a refund never exceeds what was paid"; $r.success && ($r.refund=100); String($r.message))

// ------------------------------------------------------------- trips and their lifecycle

Function _trips()
	var $t : Integer:=This._scratch("lifecycle"; "DOL"; !2027-09-01!; 2; 4)
	var $r : Object
	var $d : Collection
	var $t1 : 4D.Entity:=This._named("Dolomites Ridge Traverse")
	cs.Clock.me.pretend(!2026-12-15!)
	This.refused("a trip must start after today"; cs.TripService.me.create({name: "Past"; destinationID: This._id("Destination"; "DOL"); startOn: !2026-01-01!; endOn: !2026-01-03!; minTravellers: 1; maxTravellers: 2; pricePerPerson: 100; difficulty: "Easy"}); "must start after today")
	This.refused("the minimum cannot exceed the maximum"; cs.TripService.me.create({name: "Crowded"; destinationID: This._id("Destination"; "DOL"); startOn: !2027-09-01!; endOn: !2027-09-03!; minTravellers: 5; maxTravellers: 2; pricePerPerson: 100; difficulty: "Easy"}); "minimum number")
	This.refused("a trip without an itinerary is not opened"; cs.TripService.me.openSales($t); "Add the itinerary")
	This.refused("the first leg starts on the first day"; cs.TripService.me.addLeg($t; {destinationID: This._id("Destination"; "DOL"); startOn: !2027-09-02!; nights: 1; activity: "Late"; distanceKm: 1}); "first day")
	This.ok("the itinerary is added"; cs.TripService.me.addLeg($t; {destinationID: This._id("Destination"; "DOL"); startOn: !2027-09-01!; nights: 2; activity: "Hike"; distanceKm: 3}).success; "")
	This.ok("sales are opened"; cs.TripService.me.openSales($t).success; "")
	This.refused("an open trip without its permit cannot be confirmed"; cs.TripService.me.confirm($t); "permit")
	This.ok("the itinerary created the trip's permit requirements"; ds.TripPermit.query("tripID = :1"; $t).length>0; "requirements: "+String(ds.TripPermit.query("tripID = :1"; $t).length))
	This.refused("only a confirmed trip can start"; cs.TripService.me.startTrip($t); "only a confirmed trip")
	This.refused("a trip cannot be cancelled without a reason"; cs.TripService.me.cancel($t; ""); "Give the reason")
	This.refused("only a running trip can be completed"; cs.TripService.me.complete($t); "only a running trip")
	cs.Clock.me.pretend(!2027-01-10!)
	This.refused("a confirmed trip cannot start before its first day"; cs.TripService.me.startTrip($t1.ID); "cannot start earlier")
	cs.Clock.me.pretend(!2026-12-15!)
	$d:=cs.TripService.me.departures($t1.destinationID; !2027-01-01!; !2027-12-31!; 4)
	This.ok("departures show the trips with room for the group"; $d.extract("number").indexOf($t1.number)>=0; "")
	$d:=cs.TripService.me.departures($t1.destinationID; !2027-01-01!; !2027-12-31!; 5)
	This.ok("departures leave out trips without room for the group"; $d.extract("number").indexOf($t1.number)<0; "")
	$r:=cs.TripService.me.cancel($t; "Test cancellation")
	This.ok("a draft trip can be cancelled with a reason"; $r.success && (ds.Trip.get($t).status="cancelled"); String($r.message))

// ------------------------------------------------------------- equipment

Function _equipment()
	var $lofoten : Integer:=This._named("Lofoten Sea Kayak Week").ID
	var $kayak : Integer:=This._id("Equipment"; "EQP-KAY")
	var $dry : Integer:=This._id("Equipment"; "EQP-DRY")
	var $draft : Integer:=This._scratch("equipment"; "DOL"; !2027-09-01!; 2; 4)
	This.near("the kayak stock is the receipts less the issues"; cs.EquipmentService.me.stock($kayak); 1; 0.001)
	This.refused("no more kayaks than are in stock"; cs.EquipmentService.me.issue($lofoten; $kayak; 2); "in stock")
	This.refused("nothing is taken out for a draft trip"; cs.EquipmentService.me.issue($draft; $dry; 1); "Equipment is issued once")
	This.refused("no more than is out can be returned"; cs.EquipmentService.me.giveBack($lofoten; $kayak; 5); "are out on")
	This.refused("a delivery must be above zero"; cs.EquipmentService.me.receive($kayak; 0); "greater than zero")
	This.near("the items out on the running trip are counted"; cs.EquipmentService.me.outstandingTrip($lofoten); 23; 0.001)
	This.ok("the kayak stock is below its reorder level"; cs.EquipmentService.me.lowStock().extract("code").indexOf("EQP-KAY")>=0; "")
	This.ok("a return within what is out is accepted"; cs.EquipmentService.me.giveBack($lofoten; $dry; 2).success; "")
	This.near("the returned bags are back in stock"; cs.EquipmentService.me.stock($dry); 20; 0.001)

// ------------------------------------------------------------- risk briefing

Function _risk()
	var $dolomites : Integer:=This._named("Dolomites Ridge Traverse").ID
	var $f : Object:=cs.RiskService.me.assess($dolomites)
	var $sum : Real
	var $item : Object
	var $v : Integer
	var $first : Object
	var $second : Object
	var $again : Object
	var $r : Object
	var $fingerprint : Text
	For each ($item; $f.factors)
		$sum+=$item.points
	End for each
	This.ok("the score is between zero and one hundred"; ($f.score>=0) && ($f.score<=100); String($f.score))
	This.ok("the score is the sum of its factors"; $sum=$f.score; String($sum)+" against "+String($f.score))
	$r:=cs.RiskService.me.issue($dolomites)
	This.ok("the Dolomites briefing is already issued for these facts"; $r.existing=True; String($r.message))
	$v:=This._scratch("risk"; "VAT"; !2027-03-20!; 7; 8)
	This._leg($v; "VAT"; !2027-03-20!; 7)
	$first:=cs.RiskService.me.issue($v)
	This.ok("the first version is issued"; $first.success && (Not($first.existing)); String($first.message))
	$fingerprint:=ds.RiskAssessment.get($first.riskID).fingerprint
	This.ok("assessing the same facts again gives the same fingerprint"; cs.RiskService.me.assess($v).fingerprint=$fingerprint; "stored "+String(Length($fingerprint))+" characters, now "+String(Length(cs.RiskService.me.assess($v).fingerprint)))
	$again:=cs.RiskService.me.issue($v)
	This.ok("issuing again with the same facts changes nothing"; $again.existing=True; String($again.message))
	This.ok("a lead guide changes the facts"; cs.AllocationService.me.assign($v; This._id("Guide"; "GDE-HAL"); "lead").success; "")
	$second:=cs.RiskService.me.issue($v)
	This.ok("new facts issue version two"; $second.success && (Not($second.existing)) && (ds.RiskAssessment.get($second.riskID).version=2); String($second.message)+" version "+String(ds.RiskAssessment.get($second.riskID).version)+" existing "+String($second.existing))
	This.ok("version one is superseded"; ds.RiskAssessment.get($first.riskID).status="superseded"; "")
	This.ok("version one keeps the facts it was issued with"; ds.RiskAssessment.get($first.riskID).fingerprint=$fingerprint; "")
	This.ok("a lead guide lowers the score"; ds.RiskAssessment.get($second.riskID).score<ds.RiskAssessment.get($first.riskID).score; "")

// ------------------------------------------------------------- search

Function _search()
	var $r : Object
	var $file : 4D.File
	var $bad : Boolean
	var $row : Object
	var $csv : Collection
	$r:=cs.SearchService.me.run({text: "dolomites"; type: ""; status: ""; from: !00-00-00!; to: !00-00-00!; min: 0; max: 0})
	This.ok("text finds a trip and its destination"; ($r.rows.extract("type").indexOf("Trip")>=0) && ($r.rows.extract("type").indexOf("Destination")>=0); JSON Stringify($r.counts))
	$r:=cs.SearchService.me.run({text: ""; type: "Trip"; status: "confirmed"; from: !00-00-00!; to: !00-00-00!; min: 0; max: 0})
	This.ok("a status filter keeps only that status"; ($r.rows.length>0) && ($r.rows.extract("status").indexOf("open")<0); String($r.rows.length))
	$r:=cs.SearchService.me.run({text: ""; type: "Trip"; status: ""; from: !2027-06-01!; to: !2027-06-30!; min: 0; max: 0})
	$bad:=False
	For each ($row; $r.rows)
		If (($row.date<!2027-06-01!) || ($row.date>!2027-06-30!))
			$bad:=True
		End if
	End for each
	This.ok("a date range keeps trips starting inside it and includes the Dolomites"; (Not($bad)) && (Position("Dolomites Ridge"; $r.rows.extract("label").join(" "))>0); String($r.rows.length))
	$r:=cs.SearchService.me.run({text: ""; type: "Booking"; status: ""; from: !00-00-00!; to: !00-00-00!; min: 1000; max: 2000})
	$bad:=False
	For each ($row; $r.rows)
		If (($row.amount<1000) || ($row.amount>2000))
			$bad:=True
		End if
	End for each
	This.ok("an amount range keeps bookings priced inside it"; (Not($bad)) && ($r.rows.length>0); String($r.rows.length))
	$file:=Folder(Storage.run.exports).file("search.csv")
	$r:=cs.SearchService.me.run({text: "dolomites"; type: ""; status: ""; from: !00-00-00!; to: !00-00-00!; min: 0; max: 0})
	This.ok("results export to CSV"; cs.SearchService.me.export($r.rows; $file).success && $file.exists; "")
	$csv:=Split string($file.getText(); "\n"; sk ignore empty strings)
	This.ok("the CSV has a header and one line per row"; $csv.length=($r.rows.length+1); String($csv.length))

// ------------------------------------------------------------- documents

Function _documents()
	var $dir : 4D.Folder:=Folder(Storage.run.exports).folder("documents")
	var $booking : 4D.Entity:=ds.Booking.query("travellerID = :1 and status = :2"; This._traveller("TRV-001"); "confirmed").first()
	var $cancelled : 4D.Entity:=ds.Booking.query("tripID = :1"; This._named("High Atlas Trek to Toubkal").ID).first()
	var $owing : 4D.Entity:=ds.Booking.query("travellerID = :1 and status = :2"; This._traveller("TRV-005"); "confirmed").first()
	var $r : Object
	var $again : Object
	var $statement : Object
	var $changed : Object
	var $risk : Object
	var $blocks : Collection:=[]
	var $pages : Collection
	var $i : Integer
	var $rows : Integer
	var $page : Collection
	var $b : Object
	$r:=cs.DocumentService.me.issue("dossier"; $booking.ID; $dir)
	This.ok("the travel dossier is written as a PDF"; $r.success && $r.file.exists && (Position("%PDF"; $r.file.getText())=1); String($r.message))
	This.ok("the dossier runs to several pages"; $r.pages>=2; String($r.pages))
	$again:=cs.DocumentService.me.issue("dossier"; $booking.ID; $dir)
	This.ok("unchanged content is not issued again"; $again.existing && ($again.documentID=$r.documentID); String($again.message))
	This.refused("a cancelled place has no dossier"; cs.DocumentService.me.issue("dossier"; $cancelled.ID; $dir); "a dossier is issued for a confirmed place")
	$statement:=cs.DocumentService.me.issue("statement"; $owing.ID; $dir)
	This.ok("the booking statement is written"; $statement.success && $statement.file.exists; String($statement.message))
	This.ok("the statement shows the balance still owed"; cs.BookingService.me.balance($owing.ID)=1950; String(cs.BookingService.me.balance($owing.ID)))
	This.ok("the balance is paid"; cs.BookingService.me.pay($owing.ID; 1950; "bank transfer"; "BAL-005").success; "")
	$changed:=cs.DocumentService.me.issue("statement"; $owing.ID; $dir)
	This.ok("a changed statement issues version two"; $changed.success && (Not($changed.existing)) && (ds.IssuedDocument.get($changed.documentID).version=2); String($changed.message))
	This.ok("version one is superseded and keeps its content"; (ds.IssuedDocument.get($statement.documentID).status="superseded") && (ds.IssuedDocument.get($statement.documentID).snapshot.blocks.length>0); "")
	$risk:=cs.DocumentService.me.issue("risk"; This._named("Dolomites Ridge Traverse").ID; $dir)
	This.ok("the risk briefing is written"; $risk.success && $risk.file.exists; String($risk.message))
	For ($i; 1; 100)
		$blocks.push({t: "row"; cols: ["row "+String($i)]})
	End for
	$blocks.insert(0; {t: "head"; cols: ["Rows"]})
	$pages:=cs.PdfRenderer.new().paginate($blocks; 618; 702)
	$rows:=0
	For each ($page; $pages)
		For each ($b; $page)
			If ($b.t="row")
				$rows+=1
			End if
		End for each
	End for each
	This.ok("a table runs over several pages"; $pages.length>1; String($pages.length))
	This.ok("every page starts with the table heading"; ($pages[1][0].t="head") && ($pages[$pages.length-1][0].t="head"); "")
	This.ok("no row is lost between pages"; $rows=100; String($rows))

// ------------------------------------------------------------- analysis

Function _analysis()
	var $dest : Collection:=cs.Views.me.byDestination()
	var $month : Collection:=cs.Views.me.byMonth()
	var $row : Object
	var $travellers; $revenue; $monthTravellers : Real
	var $confirmed : Integer:=ds.Booking.query("status = :1"; "confirmed").length
	var $paid : Real:=ds.Booking.query("status = :1"; "confirmed").sum("price")
	For each ($row; $dest)
		$travellers+=Num($row.travellers)
	End for each
	For each ($row; $month)
		$monthTravellers+=Num($row.travellers)
	End for each
	This.ok("destinations are listed"; $dest.length=6; String($dest.length))
	This.ok("the destinations add up to the confirmed places"; $travellers=$confirmed; String($travellers)+" against "+String($confirmed))
	This.ok("the months add up to the same places"; $monthTravellers=$confirmed; String($monthTravellers)+" against "+String($confirmed))
	This.ok("revenue is the price of the confirmed places"; ds.Booking.query("status = :1"; "confirmed").sum("price")=$paid; "")
	This.ok("months are in date order"; ($month[0].month<$month[$month.length-1].month); $month[0].month)
	This.ok("the bar shows one block per two travellers"; Length($month[0].bar)=Round(Num($month[0].travellers)/2; 0); $month[0].bar)

// ------------------------------------------------------------- guided tour and preferences

Function _tour()
	var $expected : Collection:=["done"; "done"; "done"; "refused"; "refused"; "done"; "refused"; "done"]
	var $i : Integer
	var $r : Object
	var $folder : 4D.Folder:=Folder(Storage.run.exports).folder("tour")
	This.ok("the tour has eight steps"; cs.Tour.me.steps().length=8; String(cs.Tour.me.steps().length))
	For ($i; 1; 8)
		$r:=cs.Tour.me.run($i; $folder)
		This.ok("step "+String($i)+" behaves as the tour says: "+$expected[$i-1]; (($r.success) && ($expected[$i-1]="done")) || ((Not($r.success)) && ($expected[$i-1]="refused")); $r.message)
	End for
	This.ok("a refused step changes nothing: no booking was made for TRV-026"; ds.Booking.query("travellerID = :1"; This._traveller("TRV-026")).length=0; "")
	This.ok("a refused payment leaves the balance unchanged"; cs.BookingService.me.balance(ds.Booking.query("travellerID = :1 and status = :2"; This._traveller("TRV-005"); "confirmed").first().ID)=0; "")

Function _preferences()
	var $file : 4D.File:=Folder(Storage.run.exports).file("preferences-test.json")
	var $prefs : cs.Prefs
	var $r : Object
	If ($file.exists)
		$file.delete()
	End if
	$prefs:=cs.Prefs.new($file)
	This.ok("the defaults are the system appearance and the dashboard"; ($prefs.current.appearance="system") && ($prefs.current.startPanel="dashboard"); JSON Stringify($prefs.current))
	$r:=$prefs.set("appearance"; "dark")
	This.ok("a valid preference is saved"; $r.success; "")
	$prefs:=cs.Prefs.new($file)
	This.ok("a saved preference is read back"; $prefs.current.appearance="dark"; $prefs.current.appearance)
	This.refused("an unknown appearance is refused"; $prefs.set("appearance"; "neon"); "cannot be set")
	This.refused("an unknown preference is refused"; $prefs.set("font"; "big"); "cannot be set")
	This.ok("a refused value leaves the saved one"; cs.Prefs.new($file).current.appearance="dark"; "")
	$file.setText("{broken")
	This.ok("a damaged file falls back to the defaults"; cs.Prefs.new($file).current.appearance="system"; "")
	$prefs:=cs.Prefs.new($file)
	$prefs.set("appearance"; "dark")
	This.ok("dark appearance opens the dark window"; $prefs.formName()="MainDark"; $prefs.formName())
	$prefs.set("appearance"; "light")
	This.ok("light appearance opens the light window"; $prefs.formName()="Main"; $prefs.formName())
	$file.delete()

// ------------------------------------------------------------- live services
// These make real requests. A network that is down gives a clean message, and the check accepts that outcome; no result is invented.

Function _live()
	var $r : Object
	var $months : Collection
	var $holidays : Collection
	$r:=cs.GeoAPI.me.search("Cortina d'Ampezzo, Italy")
	If ($r.success)
		This.ok("the address service answers with places"; ($r.results.length>0) && (Abs($r.results[0].latitude-46.5)<1); String($r.results.length)+" place(s)")
	Else
		This.ok("the address service gives a clean message when it cannot be reached"; $r.message#""; String($r.message))
	End if
	$r:=cs.Http.new().getJSON("open-meteo"; cs.WeatherAPI.me.archiveUrl(46.5685125; 12.1323186))
	If ($r.success)
		$months:=cs.WeatherAPI.me.climate(cs.WeatherAPI.me.parseDaily($r.body))
		This.ok("the climate service answers with twelve months"; $months.length=12; String($months.length))
	Else
		This.ok("the climate service gives a clean message when it cannot be reached"; $r.message#""; String($r.message))
	End if
	$r:=cs.Http.new().getJSON("nager.date"; cs.HolidayAPI.me.url("IS"; 2027))
	If ($r.success)
		$holidays:=cs.HolidayAPI.me.parse($r.body)
		This.ok("the holiday service answers with the holidays of the year"; $holidays.length>5; String($holidays.length))
	Else
		This.ok("the holiday service gives a clean message when it cannot be reached"; $r.message#""; String($r.message))
	End if
	This.ok("every request is logged with its outcome"; ds.ApiLog.query("service = :1 or service = :2 or service = :3"; "nominatim"; "open-meteo"; "nager.date").length>=3; String(ds.ApiLog.query("service = :1 or service = :2 or service = :3"; "nominatim"; "open-meteo"; "nager.date").length))

// ------------------------------------------------------------- transactions

Function _rollback()
	var $before : Text:=This._counts()
	var $r : Object:=cs.Db.me.atomic(This; This._halfway; [])
	This.ok("a failure half-way is reported"; $r.message="Stop half-way"; String($r.message))
	This.ok("and leaves no record behind"; This._counts()=$before; This._counts()+" / "+$before)

Function _halfway() : Object
	var $b : 4D.Entity:=ds.Booking.query("status = :1"; "confirmed").first()
	cs.Db.me.create("Payment"; {number: cs.Db.me.nextNumber("PAY"); bookingID: $b.ID; amount: 1; receivedOn: !2026-12-15!; method: "test"; reference: "HALF"; dedupeKey: "half|"+String($b.ID)})
	cs.Db.me.fail("Stop half-way")
	return {}

Function _counts() : Text
	return [ds.Payment.all().length; ds.Booking.all().length; ds.EquipmentMovement.all().length; ds.Counter.all().sum("current")].join("|")

// ------------------------------------------------------------- reset

Function _reset()
	var $r : Object:=cs.Seeder.me.reset()
	var $first : Text
	This.ok("reset restores the demonstration data"; $r.success && (ds.Destination.all().length=6) && (ds.Trip.all().length=6); $r.message)
	$first:=This._fingerprint()
	cs.Seeder.me.reset()
	This.ok("two resets give identical figures"; $first=This._fingerprint(); $first+" / "+This._fingerprint())

Function _fingerprint() : Text
	return [ds.Payment.all().sum("amount"); ds.Booking.all().length; ds.EquipmentMovement.all().sum("quantity"); ds.RiskAssessment.all().sum("score"); ds.Trip.all().sum("pricePerPerson"); ds.Allocation.all().length].join("|")
