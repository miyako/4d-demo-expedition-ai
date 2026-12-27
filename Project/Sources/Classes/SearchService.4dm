// Search over the business records. Text is matched anywhere in the searchable fields. Filters narrow by type,
// status, dates and amounts. A date filter leaves out records that have no date; an amount filter leaves out
// records that have no amount.
singleton Class constructor()

Function run($q : Object) : Object
	var $rows : Collection:=[]
	var $counts : Object:={}
	var $text : Text:=Lowercase(String($q.text))
	var $type : Text:=String($q.type)
	var $status : Text:=String($q.status)
	var $before : Integer
	var $t : 4D.Entity
	var $tr : 4D.Entity
	var $b : 4D.Entity
	var $p : 4D.Entity
	var $g : 4D.Entity
	var $d : 4D.Entity
	var $s : 4D.Entity

	If (($type="") || ($type="Trip"))
		$before:=$rows.length
		For each ($t; ds.Trip.all())
			If (This._wanted($t.status; $status) && This._hit($t.number+" "+$t.name+" "+$t.destination.name; $text) && This._inDates($t.startOn; $q) && This._inAmounts($t.pricePerPerson; $q))
				$rows.push({type: "Trip"; id: $t.ID; label: $t.number+"  "+$t.name; detail: $t.destination.name+", "+cs.Fmt.me.day($t.startOn)+" to "+cs.Fmt.me.day($t.endOn); status: $t.status; date: $t.startOn; amount: $t.pricePerPerson})
			End if
		End for each
		$counts.Trip:=$rows.length-$before
	End if

	If (($type="") || ($type="Booking"))
		$before:=$rows.length
		For each ($b; ds.Booking.all())
			If (This._wanted($b.status; $status) && This._hit($b.number+" "+$b.traveller.name+" "+$b.trip.number; $text) && This._inDates($b.createdOn; $q) && This._inAmounts($b.price; $q))
				$rows.push({type: "Booking"; id: $b.ID; label: $b.number+"  "+$b.traveller.name; detail: $b.trip.number+" "+$b.trip.name; status: $b.status; date: $b.createdOn; amount: $b.price})
			End if
		End for each
		$counts.Booking:=$rows.length-$before
	End if

	If (($type="") || ($type="Traveller"))
		$before:=$rows.length
		For each ($p; ds.Traveller.all())
			If (This._wanted(""; $status) && This._hit($p.name+" "+$p.nationality+" "+$p.email; $text) && This._inDates(!00-00-00!; $q) && This._inAmounts(0; $q))
				$rows.push({type: "Traveller"; id: $p.ID; label: $p.name; detail: $p.nationality+", "+$p.email; status: ""; date: !00-00-00!; amount: 0})
			End if
		End for each
		$counts.Traveller:=$rows.length-$before
	End if

	If (($type="") || ($type="Guide"))
		$before:=$rows.length
		For each ($g; ds.Guide.all())
			If (This._wanted(($g.active ? "active" : "inactive"); $status) && This._hit($g.name+" "+$g.role+" "+$g.languages; $text) && This._inDates(!00-00-00!; $q) && This._inAmounts(0; $q))
				$rows.push({type: "Guide"; id: $g.ID; label: $g.name; detail: $g.role+", "+$g.languages; status: ($g.active ? "active" : "inactive"); date: !00-00-00!; amount: $g.dayRate})
			End if
		End for each
		$counts.Guide:=$rows.length-$before
	End if

	If (($type="") || ($type="Destination"))
		$before:=$rows.length
		For each ($d; ds.Destination.all())
			If (This._wanted(""; $status) && This._hit($d.name+" "+$d.countryCode+" "+$d.region; $text) && This._inDates(!00-00-00!; $q) && This._inAmounts(0; $q))
				$rows.push({type: "Destination"; id: $d.ID; label: $d.name; detail: $d.countryCode+", "+$d.region; status: ""; date: !00-00-00!; amount: 0})
			End if
		End for each
		$counts.Destination:=$rows.length-$before
	End if

	If (($type="") || ($type="Supplier"))
		$before:=$rows.length
		For each ($s; ds.Supplier.all())
			If (This._wanted($s.kind; $status) && This._hit($s.name+" "+$s.city+" "+$s.kind; $text) && This._inDates(!00-00-00!; $q) && This._inAmounts(0; $q))
				$rows.push({type: "Supplier"; id: $s.ID; label: $s.name; detail: $s.city+", "+$s.countryCode; status: $s.kind; date: !00-00-00!; amount: 0})
			End if
		End for each
		$counts.Supplier:=$rows.length-$before
	End if

	return {rows: $rows; counts: $counts}

Function _hit($haystack : Text; $text : Text) : Boolean
	return ($text="") || (Position($text; Lowercase($haystack))>0)

Function _wanted($status : Text; $wanted : Text) : Boolean
	return ($wanted="") || ($wanted=$status)

Function _inDates($d : Date; $q : Object) : Boolean
	If (($q.from=!00-00-00!) && ($q.to=!00-00-00!))
		return True
	End if
	If ($d=!00-00-00!)
		return False
	End if
	return (($q.from=!00-00-00!) || ($d>=$q.from)) && (($q.to=!00-00-00!) || ($d<=$q.to))

Function _inAmounts($a : Real; $q : Object) : Boolean
	If (($q.min=0) && ($q.max=0))
		return True
	End if
	return (($q.min=0) || ($a>=$q.min)) && (($q.max=0) || ($a<=$q.max))

// Writes rows as CSV, with a header line. Quotes inside text are doubled, as CSV requires.
Function export($rows : Collection; $file : 4D.File) : Object
	var $lines : Collection:=["type,id,label,detail,status,date,amount"]
	var $r : Object
	For each ($r; $rows)
		$lines.push(This._csv($r.type)+","+String($r.id)+","+This._csv($r.label)+","+This._csv($r.detail)+","+This._csv($r.status)+","+This._csv(cs.Fmt.me.iso($r.date))+","+String($r.amount))
	End for each
	$file.setText($lines.join("\n")+"\n")
	return {success: True; message: String($rows.length)+" rows written to "+$file.name+"."; path: $file.path}

Function _csv($t : Text) : Text
	return Char(34)+Replace string($t; Char(34); Char(34)+Char(34))+Char(34)
