// Guides: who leads and who assists a trip, for how long, and whether their first-aid certificate covers it.
singleton Class constructor()

Function assign($tripID : Integer; $guideID : Integer; $role : Text) : Object
	return cs.Db.me.atomic(This; This._assign; [$tripID; $guideID; $role])

Function _assign($tripID : Integer; $guideID : Integer; $role : Text) : Object
	var $t : 4D.Entity:=ds.Trip.get($tripID)
	var $g : 4D.Entity:=ds.Guide.get($guideID)
	var $db : cs.Db:=cs.Db.me
	var $other : 4D.Entity
	$db.require($t#Null; "Choose a trip.")
	$db.require($g#Null; "Choose a guide.")
	$db.require(["draft"; "open"; "confirmed"].indexOf($t.status)>=0; $t.number+" is "+$t.status+"; its guides cannot be changed now.")
	$db.require($g.active; $g.name+" is not active.")
	$db.require(($role="lead") || ($role="assistant"); "The role must be lead or assistant.")
	$db.require(ds.Allocation.query("tripID = :1 and guideID = :2 and status = :3"; $tripID; $guideID; "assigned").length=0; $g.name+" is already allocated to "+$t.number+".")
	$db.require($g.firstAidUntil>=$t.endOn; $g.name+"'s first-aid certificate ends "+cs.Fmt.me.day($g.firstAidUntil)+", before "+$t.number+" ends on "+cs.Fmt.me.day($t.endOn)+".")
	For each ($other; ds.Allocation.query("guideID = :1 and status = :2"; $guideID; "assigned"))
		$db.require(Not(cs.CapacityService.me.sharesDays($other.startOn; $other.endOn; $t.startOn; $t.endOn)); $g.name+" is already allocated to "+$other.trip.number+" from "+cs.Fmt.me.day($other.startOn)+" to "+cs.Fmt.me.day($other.endOn)+".")
	End for each
	$db.create("Allocation"; {tripID: $tripID; guideID: $guideID; role: $role; status: "assigned"; startOn: $t.startOn; endOn: $t.endOn})
	return {message: $g.name+" is allocated to "+$t.number+" as "+$role+"."}

Function release($allocationID : Integer) : Object
	return cs.Db.me.atomic(This; This._release; [$allocationID])

Function _release($allocationID : Integer) : Object
	var $a : 4D.Entity:=ds.Allocation.get($allocationID)
	cs.Db.me.require($a#Null; "Choose an allocation.")
	cs.Db.me.require(["draft"; "open"; "confirmed"].indexOf($a.trip.status)>=0; $a.trip.number+" is "+$a.trip.status+"; its guides cannot be changed now.")
	cs.Db.me.move($a; ["assigned"]; "released"; $a.guide.name)
	return {message: $a.guide.name+" is released from "+$a.trip.number+"."}

Function leadAssigned($tripID : Integer) : Boolean
	return ds.Allocation.query("tripID = :1 and role = :2 and status = :3"; $tripID; "lead"; "assigned").length>0
