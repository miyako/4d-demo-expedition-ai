// Equipment stock: every change is a movement, so stock is the sum of the ledger and can never go negative.
singleton Class constructor()

// Receipts are positive, issues to a trip are negative, returns are positive again.
Function stock($equipmentID : Integer) : Real
	return ds.EquipmentMovement.query("equipmentID = :1"; $equipmentID).sum("quantity")

// Items of one kind that are out on one trip.
Function outstanding($tripID : Integer; $equipmentID : Integer) : Real
	return -ds.EquipmentMovement.query("tripID = :1 and equipmentID = :2"; $tripID; $equipmentID).sum("quantity")

Function outstandingTrip($tripID : Integer) : Real
	return -ds.EquipmentMovement.query("tripID = :1"; $tripID).sum("quantity")

Function receive($equipmentID : Integer; $qty : Real) : Object
	return cs.Db.me.atomic(This; This._receive; [$equipmentID; $qty])

Function _receive($equipmentID : Integer; $qty : Real) : Object
	var $e : 4D.Entity:=ds.Equipment.get($equipmentID)
	cs.Db.me.require($e#Null; "Choose an item of equipment.")
	cs.Db.me.require($qty>0; "A delivery must be greater than zero.")
	cs.Db.me.create("EquipmentMovement"; {equipmentID: $equipmentID; onDay: cs.Clock.me.today(); quantity: $qty; reason: "receipt"})
	return {message: String($qty)+" "+$e.name+" received; stock is now "+String(This.stock($equipmentID))+"."}

Function issue($tripID : Integer; $equipmentID : Integer; $qty : Real) : Object
	return cs.Db.me.atomic(This; This._issue; [$tripID; $equipmentID; $qty])

Function _issue($tripID : Integer; $equipmentID : Integer; $qty : Real) : Object
	var $t : 4D.Entity:=ds.Trip.get($tripID)
	var $e : 4D.Entity:=ds.Equipment.get($equipmentID)
	var $free : Real
	cs.Db.me.require($t#Null; "Choose a trip.")
	cs.Db.me.require($e#Null; "Choose an item of equipment.")
	cs.Db.me.require(["confirmed"; "running"].indexOf($t.status)>=0; "Equipment is issued once the trip is confirmed; "+$t.number+" is "+$t.status+".")
	cs.Db.me.require($qty>0; "Issue at least one item.")
	$free:=This.stock($equipmentID)
	cs.Db.me.require($free>=$qty; "Only "+String($free)+" "+$e.name+" in stock; "+String($qty)+" needed.")
	cs.Db.me.create("EquipmentMovement"; {equipmentID: $equipmentID; tripID: $tripID; onDay: cs.Clock.me.today(); quantity: -$qty; reason: "issue"})
	return {message: String($qty)+" "+$e.name+" issued to "+$t.number+"."}

Function giveBack($tripID : Integer; $equipmentID : Integer; $qty : Real) : Object
	return cs.Db.me.atomic(This; This._giveBack; [$tripID; $equipmentID; $qty])

Function _giveBack($tripID : Integer; $equipmentID : Integer; $qty : Real) : Object
	var $t : 4D.Entity:=ds.Trip.get($tripID)
	var $e : 4D.Entity:=ds.Equipment.get($equipmentID)
	var $out : Real
	cs.Db.me.require($t#Null; "Choose a trip.")
	cs.Db.me.require($e#Null; "Choose an item of equipment.")
	cs.Db.me.require($qty>0; "Return at least one item.")
	$out:=This.outstanding($tripID; $equipmentID)
	cs.Db.me.require($qty<=$out; "Only "+String($out)+" "+$e.name+" are out on "+$t.number+".")
	cs.Db.me.create("EquipmentMovement"; {equipmentID: $equipmentID; tripID: $tripID; onDay: cs.Clock.me.today(); quantity: $qty; reason: "return"})
	return {message: String($qty)+" "+$e.name+" returned from "+$t.number+"."}

// Items whose stock has fallen below the level at which they must be reordered.
Function lowStock() : Collection
	var $out : Collection:=[]
	var $e : 4D.Entity
	var $s : Real
	For each ($e; ds.Equipment.all().orderBy("name"))
		$s:=This.stock($e.ID)
		If ($s<$e.reorderLevel)
			$out.push({code: $e.code; name: $e.name; stock: $s; reorderLevel: $e.reorderLevel})
		End if
	End for each
	return $out
