// Capacity of beds, seats and guides. Each check reads the records that already hold a place, so nothing is over-sold.
singleton Class constructor()

// Two spans of days overlap when they share at least one day. Both ends are included.
Function sharesDays($start1 : Date; $end1 : Date; $start2 : Date; $end2 : Date) : Boolean
	return ($start1<=$end2) && ($start2<=$end1)

// Two stays overlap when they share at least one night. A stay of no nights holds no night.
Function sharesNights($start1 : Date; $nights1 : Integer; $start2 : Date; $nights2 : Integer) : Boolean
	If (($nights1<=0) || ($nights2<=0))
		return False
	End if
	return ($start1<($start2+$nights2)) && ($start2<($start1+$nights1))

// Beds of an accommodation still free for the given nights. $exceptStayID is ignored, so a stay can be re-checked.
Function bedsFree($accommodationID : Integer; $startOn : Date; $nights : Integer; $exceptStayID : Integer) : Integer
	var $a : 4D.Entity:=ds.Accommodation.get($accommodationID)
	var $s : 4D.Entity
	var $used : Integer
	cs.Db.me.require($a#Null; "Choose an accommodation.")
	For each ($s; ds.AccommodationStay.query("accommodationID = :1 and status = :2"; $accommodationID; "confirmed"))
		If (($s.ID#$exceptStayID) && This.sharesNights($s.startOn; $s.nights; $startOn; $nights))
			$used+=$s.beds
		End if
	End for each
	return $a.beds-$used

// Seats of a vehicle still free on one departure day.
Function seatsFree($vehicleID : Integer; $departOn : Date) : Integer
	var $v : 4D.Entity:=ds.Vehicle.get($vehicleID)
	var $t : 4D.Entity
	var $used : Integer
	cs.Db.me.require($v#Null; "Choose a vehicle.")
	For each ($t; ds.TransportBooking.query("vehicleID = :1 and status = :2 and departOn = :3"; $vehicleID; "confirmed"; $departOn))
		$used+=$t.seats
	End for each
	return $v.seats-$used

// Travellers the guides allocated to a trip can lead together.
Function groupCapacity($tripID : Integer) : Integer
	var $al : 4D.Entity
	var $n : Integer
	For each ($al; ds.Allocation.query("tripID = :1 and status = :2"; $tripID; "assigned"))
		$n+=$al.guide.maxGroup
	End for each
	return $n

Function travellersBooked($tripID : Integer) : Integer
	return ds.Booking.query("tripID = :1 and status = :2"; $tripID; "confirmed").length

Function placesLeft($tripID : Integer) : Integer
	var $t : 4D.Entity:=ds.Trip.get($tripID)
	cs.Db.me.require($t#Null; "Choose a trip.")
	return $t.maxTravellers-This.travellersBooked($tripID)
