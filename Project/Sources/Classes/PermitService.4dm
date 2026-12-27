// Permits: what each trip needs, how many working days the authority takes, and the grant that makes a departure confirmable.
singleton Class constructor()

Function isWeekend($d : Date) : Boolean
	var $w : Integer:=Day number($d)
	return ($w=1) || ($w=7)

// The day that is $days working days after $from. Weekends and the public holidays of $country do not count.
Function workingDaysAfter($from : Date; $days : Integer; $country : Text) : Date
	var $d : Date:=$from
	var $n : Integer
	While ($n<$days)
		$d:=$d+1
		If ((Not(This.isWeekend($d))) && (Not(cs.HolidayAPI.me.isHoliday($country; $d))))
			$n+=1
		End if
	End while
	return $d

// Adds the permits each destination of the itinerary needs. Adding a leg elsewhere adds the permits of that place.
Function require($tripID : Integer)
	var $leg : 4D.Entity
	var $p : 4D.Entity
	var $seen : Collection:=[]
	For each ($leg; ds.Leg.query("tripID = :1 and destinationID # :2"; $tripID; 0).orderBy("seq"))
		If ($seen.indexOf($leg.destinationID)<0)
			$seen.push($leg.destinationID)
			For each ($p; ds.Permit.query("destinationID = :1"; $leg.destinationID))
				If (ds.TripPermit.query("tripID = :1 and permitID = :2"; $tripID; $p.ID).length=0)
					cs.Db.me.create("TripPermit"; {tripID: $tripID; permitID: $p.ID; status: "required"; dedupeKey: String($tripID)+"|"+String($p.ID)})
				End if
			End for each
		End if
	End for each

Function allGranted($tripID : Integer) : Boolean
	var $all : Integer:=ds.TripPermit.query("tripID = :1"; $tripID).length
	var $granted : Integer:=ds.TripPermit.query("tripID = :1 and status = :2"; $tripID; "granted").length
	return $all=$granted

Function apply($tripPermitID : Integer; $onDate : Date) : Object
	return cs.Db.me.atomic(This; This._apply; [$tripPermitID; $onDate])

Function _apply($tripPermitID : Integer; $onDate : Date) : Object
	var $tp : 4D.Entity:=ds.TripPermit.get($tripPermitID)
	var $db : cs.Db:=cs.Db.me
	var $due : Date
	var $country : Text
	var $note : Text:=""
	$db.require($tp#Null; "Choose a permit.")
	$db.require($tp.status="required"; $tp.permit.name+" is "+$tp.status+"; only a permit not yet applied for can be applied for.")
	$country:=$tp.permit.destination.countryCode
	$due:=This.workingDaysAfter($onDate; $tp.permit.leadDays; $country)
	If (Not(cs.HolidayAPI.me.calendarKnown($country)))
		$note:=" No public-holiday calendar is stored for "+$country+", so only weekends were skipped."
	End if
	$db.require($due<=$tp.trip.startOn; "The permit takes "+String($tp.permit.leadDays)+" working days: applying on "+cs.Fmt.me.day($onDate)+" finishes on "+cs.Fmt.me.day($due)+", after "+$tp.trip.number+" starts on "+cs.Fmt.me.day($tp.trip.startOn)+".")
	$tp.appliedOn:=$onDate
	$tp.dueOn:=$due
	$tp.status:="applied"
	$db.save($tp)
	$db.audit($tp; "applied"; "required"; "applied"; $tp.permit.name)
	return {message: $tp.permit.name+" applied for, due "+cs.Fmt.me.day($due)+"."+$note}

Function grant($tripPermitID : Integer; $onDate : Date) : Object
	return cs.Db.me.atomic(This; This._grant; [$tripPermitID; $onDate])

Function _grant($tripPermitID : Integer; $onDate : Date) : Object
	var $tp : 4D.Entity:=ds.TripPermit.get($tripPermitID)
	var $db : cs.Db:=cs.Db.me
	var $validUntil : Date
	$db.require($tp#Null; "Choose a permit.")
	$db.require($tp.status="applied"; $tp.permit.name+" is "+$tp.status+"; only an application can be granted.")
	$validUntil:=$onDate+$tp.permit.validDays
	$db.require($validUntil>=$tp.trip.endOn; $tp.permit.name+" would expire on "+cs.Fmt.me.day($validUntil)+", before "+$tp.trip.number+" ends on "+cs.Fmt.me.day($tp.trip.endOn)+".")
	$tp.grantedOn:=$onDate
	$tp.validUntil:=$validUntil
	$tp.status:="granted"
	$db.save($tp)
	$db.audit($tp; "granted"; "applied"; "granted"; $tp.permit.name)
	return {message: $tp.permit.name+" granted, valid until "+cs.Fmt.me.day($validUntil)+"."}

Function refuse($tripPermitID : Integer; $reason : Text) : Object
	return cs.Db.me.atomic(This; This._refuse; [$tripPermitID; $reason])

Function _refuse($tripPermitID : Integer; $reason : Text) : Object
	var $tp : 4D.Entity:=ds.TripPermit.get($tripPermitID)
	cs.Db.me.require($tp#Null; "Choose a permit.")
	cs.Db.me.require($reason#""; "Give the reason for the refusal.")
	cs.Db.me.move($tp; ["applied"]; "refused"; $reason)
	return {message: $tp.permit.name+" refused: "+$reason}
