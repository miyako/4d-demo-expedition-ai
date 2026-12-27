// Bookings and payments: a traveller's place on a trip, priced when it is booked, and money that never exceeds that price.
singleton Class constructor()

Function book($tripID : Integer; $travellerID : Integer) : Object
	return cs.Db.me.atomic(This; This._book; [$tripID; $travellerID])

Function _book($tripID : Integer; $travellerID : Integer) : Object
	var $t : 4D.Entity:=ds.Trip.get($tripID)
	var $p : 4D.Entity:=ds.Traveller.get($travellerID)
	var $db : cs.Db:=cs.Db.me
	var $cap : cs.CapacityService:=cs.CapacityService.me
	var $b : 4D.Entity
	var $booked; $guides : Integer
	$db.require($t#Null; "Choose a trip.")
	$db.require($p#Null; "Choose a traveller.")
	$db.require(["open"; "confirmed"].indexOf($t.status)>=0; $t.number+" is "+$t.status+"; places cannot be booked now.")
	$db.require(ds.Booking.query("tripID = :1 and travellerID = :2 and status = :3"; $tripID; $travellerID; "confirmed").length=0; $p.name+" already has a place on "+$t.number+".")
	$booked:=$cap.travellersBooked($tripID)
	$db.require($booked<$t.maxTravellers; $t.number+" is full: "+String($booked)+" of "+String($t.maxTravellers)+" places are sold.")
	$guides:=$cap.groupCapacity($tripID)
	$db.require(($booked+1)<=$guides; "The guides allocated can lead only "+String($guides)+" travellers, and "+String($booked)+" are booked.")
	$db.require($p.passportExpiresOn>=($t.endOn+90); $p.name+"'s passport expires "+cs.Fmt.me.day($p.passportExpiresOn)+"; it must be valid for 90 days after the trip ends.")
	$b:=$db.create("Booking"; {number: $db.nextNumber("BKG"); tripID: $tripID; travellerID: $travellerID; status: "confirmed"; price: $t.pricePerPerson; createdOn: cs.Clock.me.today()})
	$db.audit($b; "booked"; ""; "confirmed"; $p.name)
	return {bookingID: $b.ID; message: $b.number+" confirmed for "+$p.name+"."}

// Cancels a place. The refund follows the notice given: 100 % from 60 days, 50 % from 30 days, none before.
Function cancelBooking($bookingID : Integer; $reason : Text) : Object
	return cs.Db.me.atomic(This; This._cancelBooking; [$bookingID; $reason])

Function _cancelBooking($bookingID : Integer; $reason : Text) : Object
	var $b : 4D.Entity:=ds.Booking.get($bookingID)
	var $refund : Real
	cs.Db.me.require($b#Null; "Choose a booking.")
	cs.Db.me.require(["open"; "confirmed"].indexOf($b.trip.status)>=0; "Places on "+$b.trip.number+" cannot be cancelled now.")
	cs.Db.me.require($reason#""; "Give the reason for the cancellation.")
	$refund:=This.cancelInside($b; $reason; This.refundPercent($b.trip.startOn))
	return {refund: $refund; message: $b.number+" cancelled. Refunded "+cs.Fmt.me.money($refund)+"."}

Function refundPercent($startOn : Date) : Real
	var $days : Integer:=Num($startOn-cs.Clock.me.today())
	Case of
		: ($days>=60)
			return 100
		: ($days>=30)
			return 50
		Else
			return 0
	End case

// Cancels a booking inside the caller's transaction and records the refund as a negative payment. Returns the refund.
Function cancelInside($b : 4D.Entity; $reason : Text; $percent : Real) : Real
	var $db : cs.Db:=cs.Db.me
	var $paid; $due; $refund : Real
	$paid:=This.netPaid($b.ID)
	$due:=$b.price*$percent/100
	$refund:=($paid<$due) ? $paid : $due
	$refund:=Round($refund; 2)
	If ($refund>0)
		$db.create("Payment"; {number: $db.nextNumber("PAY"); bookingID: $b.ID; amount: -$refund; receivedOn: cs.Clock.me.today(); method: "refund"; reference: "REF-"+$b.number; dedupeKey: String($b.ID)+"|REF"})
	End if
	$b.cancelledOn:=cs.Clock.me.today()
	$b.cancelReason:=$reason
	$db.move($b; ["confirmed"]; "cancelled"; $reason)
	return $refund

Function netPaid($bookingID : Integer) : Real
	return ds.Payment.query("bookingID = :1"; $bookingID).sum("amount")

Function balance($bookingID : Integer) : Real
	var $b : 4D.Entity:=ds.Booking.get($bookingID)
	cs.Db.me.require($b#Null; "Choose a booking.")
	return Round($b.price-This.netPaid($bookingID); 2)

// Records a payment. The same reference for the same booking is recorded once; a second call changes nothing.
Function pay($bookingID : Integer; $amount : Real; $method : Text; $reference : Text) : Object
	return cs.Db.me.atomic(This; This._pay; [$bookingID; $amount; $method; $reference])

Function _pay($bookingID : Integer; $amount : Real; $method : Text; $reference : Text) : Object
	var $b : 4D.Entity:=ds.Booking.get($bookingID)
	var $db : cs.Db:=cs.Db.me
	var $old : 4D.Entity
	var $key : Text
	var $net : Real
	$db.require($b#Null; "Choose a booking.")
	$db.require($reference#""; "Every payment needs a reference, so that it is not recorded twice.")
	$key:=String($bookingID)+"|"+$reference
	$old:=ds.Payment.query("dedupeKey = :1"; $key).first()
	If ($old#Null)
		return {paymentID: $old.ID; message: "Payment "+$reference+" was already recorded as "+$old.number+"."}
	End if
	$db.require($b.status="confirmed"; $b.number+" is "+$b.status+"; it takes no payments.")
	$db.require($amount>0; "A payment must be greater than zero.")
	$net:=This.netPaid($bookingID)
	$db.require(($net+$amount)<=($b.price+0.005); "This payment would exceed the price by "+cs.Fmt.me.money($net+$amount-$b.price)+".")
	$old:=$db.create("Payment"; {number: $db.nextNumber("PAY"); bookingID: $bookingID; amount: Round($amount; 2); receivedOn: cs.Clock.me.today(); method: $method; reference: $reference; dedupeKey: $key})
	return {paymentID: $old.ID; message: $old.number+" recorded: "+cs.Fmt.me.money($amount)+"."}
