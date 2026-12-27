// Trips: a departure from draft to completed, its itinerary, and the checks each step needs before it may happen.
singleton Class constructor()

Function create($v : Object) : Object
	return cs.Db.me.atomic(This; This._create; [$v])

Function _create($v : Object) : Object
	var $db : cs.Db:=cs.Db.me
	var $t : 4D.Entity
	var $today : Date:=cs.Clock.me.today()
	$db.require((Value type($v.name)=Is text) && ($v.name#""); "Give the trip a name.")
	$db.require(ds.Destination.get(Num($v.destinationID))#Null; "Choose a destination.")
	$db.require($v.endOn>$v.startOn; "The trip must end after it starts.")
	$db.require($v.startOn>$today; "A trip must start after today.")
	$db.require(($v.minTravellers>=1) && ($v.minTravellers<=$v.maxTravellers); "The minimum number of travellers must be at least one and not more than the maximum.")
	$db.require($v.pricePerPerson>0; "Set a price per person.")
	$t:=$db.create("Trip"; {number: $db.nextNumber("TRP"); destinationID: $v.destinationID; name: $v.name; status: "draft"; startOn: $v.startOn; endOn: $v.endOn; minTravellers: $v.minTravellers; maxTravellers: $v.maxTravellers; pricePerPerson: $v.pricePerPerson; difficulty: $v.difficulty; createdOn: $today})
	$db.audit($t; "created"; ""; "draft"; $t.number)
	cs.PermitService.me.require($t.ID)
	return {tripID: $t.ID; message: $t.number+" created as a draft."}

// Adds the next leg. Legs follow each other without gaps and stay inside the trip dates.
Function addLeg($tripID : Integer; $v : Object) : Object
	return cs.Db.me.atomic(This; This._addLeg; [$tripID; $v])

Function _addLeg($tripID : Integer; $v : Object) : Object
	var $t : 4D.Entity:=ds.Trip.get($tripID)
	var $last : 4D.Entity
	var $seq : Integer
	var $end : Date
	var $db : cs.Db:=cs.Db.me
	$db.require($t#Null; "Choose a trip.")
	$db.require(["draft"; "open"].indexOf($t.status)>=0; $t.number+" is "+$t.status+"; its itinerary is closed.")
	$db.require(ds.Destination.get(Num($v.destinationID))#Null; "Choose a destination for the leg.")
	$db.require($v.nights>=0; "A leg needs zero or more nights.")
	$db.require(($v.startOn>=$t.startOn) && ($v.startOn<=$t.endOn); "A leg must fall within the trip dates.")
	$last:=$t.legs.orderBy("seq desc").first()
	If ($last=Null)
		$seq:=1
		$db.require($v.startOn=$t.startOn; "The first leg must start on the first day of the trip.")
	Else
		$seq:=$last.seq+1
		$end:=$last.startOn+$last.nights
		$db.require($v.startOn=$end; "Leg "+String($seq)+" must start on "+cs.Fmt.me.day($end)+", when leg "+String($last.seq)+" ends.")
	End if
	$db.require(($v.startOn+$v.nights)<=$t.endOn; "Leg "+String($seq)+" would end after "+$t.number+" ends on "+cs.Fmt.me.day($t.endOn)+".")
	$db.create("Leg"; {tripID: $tripID; seq: $seq; destinationID: $v.destinationID; startOn: $v.startOn; nights: $v.nights; activity: $v.activity; distanceKm: $v.distanceKm})
	cs.PermitService.me.require($t.ID)
	return {legSeq: $seq; message: "Leg "+String($seq)+" added to "+$t.number+"."}

// Opens sales. The itinerary must cover the trip from its first to its last day.
Function openSales($tripID : Integer) : Object
	return cs.Db.me.atomic(This; This._openSales; [$tripID])

Function _openSales($tripID : Integer) : Object
	var $t : 4D.Entity:=ds.Trip.get($tripID)
	var $last : 4D.Entity
	var $db : cs.Db:=cs.Db.me
	$db.require($t#Null; "Choose a trip.")
	$last:=$t.legs.orderBy("seq desc").first()
	$db.require($last#Null; "Add the itinerary before opening sales.")
	$db.require(($last.startOn+$last.nights)=$t.endOn; "The itinerary must end on the last day of the trip.")
	$db.require($t.pricePerPerson>0; "Set a price before opening sales.")
	$t.openedOn:=cs.Clock.me.today()
	$db.move($t; ["draft"]; "open"; "Sales opened")
	return {message: $t.number+" is open for bookings."}

// Confirms the departure: every permit granted, a lead guide, enough bookings, and beds for each night.
Function confirm($tripID : Integer) : Object
	return cs.Db.me.atomic(This; This._confirm; [$tripID])

Function _confirm($tripID : Integer) : Object
	var $t : 4D.Entity:=ds.Trip.get($tripID)
	var $db : cs.Db:=cs.Db.me
	var $cap : cs.CapacityService:=cs.CapacityService.me
	var $leg : 4D.Entity
	var $booked : Integer
	$db.require($t#Null; "Choose a trip.")
	$db.require($t.status="open"; $t.number+" is "+$t.status+"; only an open trip can be confirmed.")
	$db.require(cs.PermitService.me.allGranted($tripID); "Not every permit is granted yet.")
	$db.require(cs.AllocationService.me.leadAssigned($tripID); "A lead guide must be allocated before confirmation.")
	$booked:=$cap.travellersBooked($tripID)
	$db.require($booked>=$t.minTravellers; "Only "+String($booked)+" travellers are booked; the minimum is "+String($t.minTravellers)+".")
	$db.require($cap.groupCapacity($tripID)>=$booked; "The guides allocated can lead only "+String($cap.groupCapacity($tripID))+" travellers, and "+String($booked)+" are booked.")
	For each ($leg; $t.legs)
		If ($leg.nights>0)
			$db.require(ds.AccommodationStay.query("legID = :1 and status = :2"; $leg.ID; "confirmed").length>0; "Leg "+String($leg.seq)+" has no beds reserved.")
		End if
	End for each
	$t.confirmedOn:=cs.Clock.me.today()
	$db.move($t; ["open"]; "confirmed"; "Departure confirmed with "+String($booked)+" travellers")
	return {message: $t.number+" is confirmed with "+String($booked)+" travellers."}

Function startTrip($tripID : Integer) : Object
	return cs.Db.me.atomic(This; This._startTrip; [$tripID])

Function _startTrip($tripID : Integer) : Object
	var $t : 4D.Entity:=ds.Trip.get($tripID)
	var $db : cs.Db:=cs.Db.me
	$db.require($t#Null; "Choose a trip.")
	$db.require($t.status="confirmed"; $t.number+" is "+$t.status+"; only a confirmed trip can start.")
	$db.require(cs.Clock.me.today()>=$t.startOn; $t.number+" starts on "+cs.Fmt.me.day($t.startOn)+"; it cannot start earlier.")
	$db.move($t; ["confirmed"]; "running"; "Departed")
	return {message: $t.number+" has departed."}

// Completes a trip once it has ended and every item of equipment is back in stock.
Function complete($tripID : Integer) : Object
	return cs.Db.me.atomic(This; This._complete; [$tripID])

Function _complete($tripID : Integer) : Object
	var $t : 4D.Entity:=ds.Trip.get($tripID)
	var $db : cs.Db:=cs.Db.me
	var $out : Real
	$db.require($t#Null; "Choose a trip.")
	$db.require($t.status="running"; $t.number+" is "+$t.status+"; only a running trip can be completed.")
	$db.require(cs.Clock.me.today()>=$t.endOn; $t.number+" ends on "+cs.Fmt.me.day($t.endOn)+"; it can be completed from that day.")
	$out:=cs.EquipmentService.me.outstandingTrip($tripID)
	$db.require($out=0; String($out)+" item(s) are still out on "+$t.number+"; return them first.")
	$t.completedOn:=cs.Clock.me.today()
	$db.move($t; ["running"]; "completed"; "Trip completed")
	return {message: $t.number+" is completed."}

// Cancels a trip before it departs. Confirmed bookings are refunded in full and the guides and beds are released.
Function cancel($tripID : Integer; $reason : Text) : Object
	return cs.Db.me.atomic(This; This._cancel; [$tripID; $reason])

Function _cancel($tripID : Integer; $reason : Text) : Object
	var $t : 4D.Entity:=ds.Trip.get($tripID)
	var $db : cs.Db:=cs.Db.me
	var $b; $a; $s; $x : 4D.Entity
	var $refunded : Real
	$db.require($t#Null; "Choose a trip.")
	$db.require(["draft"; "open"; "confirmed"].indexOf($t.status)>=0; $t.number+" is "+$t.status+"; it cannot be cancelled now.")
	$db.require($reason#""; "Give the reason for the cancellation.")
	For each ($b; $t.bookings.query("status = :1"; "confirmed"))
		$refunded+=cs.BookingService.me.cancelInside($b; "Trip cancelled: "+$reason; 100)
	End for each
	For each ($a; $t.allocations.query("status = :1"; "assigned"))
		$a.status:="released"
		$db.save($a)
	End for each
	For each ($s; $t.stays.query("status = :1"; "confirmed"))
		$s.status:="cancelled"
		$db.save($s)
	End for each
	For each ($x; $t.transports.query("status = :1"; "confirmed"))
		$x.status:="cancelled"
		$db.save($x)
	End for each
	$t.cancelledOn:=cs.Clock.me.today()
	$t.cancelReason:=$reason
	$db.move($t; ["draft"; "open"; "confirmed"]; "cancelled"; $reason)
	return {refunded: $refunded; message: $t.number+" cancelled. Refunds of "+cs.Fmt.me.money($refunded)+" were recorded."}

// Departures of one destination that have room for the travellers, for the availability search.
Function departures($destinationID : Integer; $from : Date; $to : Date; $travellers : Integer) : Collection
	var $out : Collection:=[]
	var $t : 4D.Entity
	var $left : Integer
	For each ($t; ds.Trip.query("destinationID = :1 and status in :2 and startOn >= :3 and startOn <= :4"; $destinationID; ["open"; "confirmed"]; $from; $to).orderBy("startOn"))
		$left:=cs.CapacityService.me.placesLeft($t.ID)
		If ($left>=$travellers)
			$out.push({tripID: $t.ID; number: $t.number; name: $t.name; status: $t.status; startOn: $t.startOn; endOn: $t.endOn; placesLeft: $left; pricePerPerson: $t.pricePerPerson; total: Round($travellers*$t.pricePerPerson; 2)})
		End if
	End for each
	return $out

// Reserves beds for one leg. The beds must be free for every night of the leg, and the accommodation must be in its destination.
Function reserveLodging($legID : Integer; $accommodationID : Integer; $beds : Integer) : Object
	return cs.Db.me.atomic(This; This._reserveLodging; [$legID; $accommodationID; $beds])

Function _reserveLodging($legID : Integer; $accommodationID : Integer; $beds : Integer) : Object
	var $leg : 4D.Entity:=ds.Leg.get($legID)
	var $a : 4D.Entity:=ds.Accommodation.get($accommodationID)
	var $db : cs.Db:=cs.Db.me
	var $free : Integer
	var $s : 4D.Entity
	$db.require($leg#Null; "Choose a leg.")
	$db.require($a#Null; "Choose an accommodation.")
	$db.require(["draft"; "open"; "confirmed"].indexOf($leg.trip.status)>=0; $leg.trip.number+" is "+$leg.trip.status+"; its beds cannot be changed now.")
	$db.require($leg.nights>0; "Leg "+String($leg.seq)+" has no night to book.")
	$db.require($a.destinationID=$leg.destinationID; $a.name+" is not in "+$leg.destination.name+".")
	$db.require($beds>0; "Reserve at least one bed.")
	$free:=cs.CapacityService.me.bedsFree($accommodationID; $leg.startOn; $leg.nights; 0)
	$db.require($beds<=$free; $a.name+" has only "+String($free)+" beds free from "+cs.Fmt.me.day($leg.startOn)+" for "+String($leg.nights)+" nights.")
	$s:=$db.create("AccommodationStay"; {legID: $legID; tripID: $leg.tripID; accommodationID: $accommodationID; beds: $beds; startOn: $leg.startOn; nights: $leg.nights; cost: Round($beds*$leg.nights*$a.pricePerBedNight; 2); status: "confirmed"})
	return {stayID: $s.ID; message: String($beds)+" beds at "+$a.name+" for leg "+String($leg.seq)+"."}

// Reserves seats on a vehicle for the day a leg starts. The vehicle must serve the leg's destination.
Function reserveTransport($legID : Integer; $vehicleID : Integer; $seats : Integer) : Object
	return cs.Db.me.atomic(This; This._reserveTransport; [$legID; $vehicleID; $seats])

Function _reserveTransport($legID : Integer; $vehicleID : Integer; $seats : Integer) : Object
	var $leg : 4D.Entity:=ds.Leg.get($legID)
	var $v : 4D.Entity:=ds.Vehicle.get($vehicleID)
	var $db : cs.Db:=cs.Db.me
	var $free : Integer
	var $x : 4D.Entity
	$db.require($leg#Null; "Choose a leg.")
	$db.require($v#Null; "Choose a vehicle.")
	$db.require(["draft"; "open"; "confirmed"].indexOf($leg.trip.status)>=0; $leg.trip.number+" is "+$leg.trip.status+"; its transport cannot be changed now.")
	$db.require($v.destinationID=$leg.destinationID; $v.name+" does not serve "+$leg.destination.name+".")
	$db.require($seats>0; "Reserve at least one seat.")
	$free:=cs.CapacityService.me.seatsFree($vehicleID; $leg.startOn)
	$db.require($seats<=$free; $v.name+" has only "+String($free)+" seats free on "+cs.Fmt.me.day($leg.startOn)+".")
	$x:=$db.create("TransportBooking"; {legID: $legID; tripID: $leg.tripID; vehicleID: $vehicleID; seats: $seats; departOn: $leg.startOn; cost: Round($seats*$v.pricePerSeat; 2); status: "confirmed"})
	return {transportID: $x.ID; message: String($seats)+" seats on "+$v.name+" for leg "+String($leg.seq)+"."}
