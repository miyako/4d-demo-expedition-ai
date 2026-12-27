// Operational risk briefing: the factors an operator can see and act on, scored, and issued as a versioned record.
// Issuing again with the same facts changes nothing; new facts issue a new version and supersede the old one.
singleton Class constructor()

// The factors of one trip, each with its points and the figure behind it.
Function factors($tripID : Integer) : Collection
	var $t : 4D.Entity:=ds.Trip.get($tripID)
	var $out : Collection:=[]
	var $leg; $al : 4D.Entity
	var $alt; $pts : Real
	var $climate : 4D.Entity
	var $cap : cs.CapacityService:=cs.CapacityService.me
	var $booked; $capacity; $pending : Integer
	var $certificate : Text:=""
	cs.Db.me.require($t#Null; "Choose a trip.")

	For each ($leg; $t.legs)
		If ($leg.destination.altitude>$alt)
			$alt:=$leg.destination.altitude
		End if
	End for each
	Case of
		: ($alt>=4000)
			$pts:=30
		: ($alt>=3000)
			$pts:=20
		: ($alt>=2000)
			$pts:=10
		Else
			$pts:=0
	End case
	$out.push({factor: "Altitude"; points: $pts; detail: "Highest point on the route "+String($alt)+" m."})

	$climate:=ds.ClimateMonth.query("destinationID = :1 and month = :2"; $t.destinationID; String(Month of($t.startOn); "00")).first()
	If ($climate=Null)
		$out.push({factor: "Climate"; points: 0; detail: "No climate data is stored for this month; refresh it from Open-Meteo."})
	Else
		$pts:=0
		If ($climate.minTempC<=-10)
			$pts+=15
		Else
			If ($climate.minTempC<=0)
				$pts+=8
			End if
		End if
		If ($climate.rainDays>=10)
			$pts+=5
		End if
		$out.push({factor: "Climate"; points: $pts; detail: "Month of departure: mean "+String($climate.meanTempC)+" °C, lowest "+String($climate.minTempC)+" °C, "+String($climate.rainDays)+" rain days."})
	End if

	$pending:=ds.TripPermit.query("tripID = :1 and status != :2"; $t.ID; "granted").length
	$out.push({factor: "Permits"; points: ($pending>0) ? 25 : 0; detail: ($pending>0) ? (String($pending)+" permit(s) not granted yet.") : "Every permit is granted."})

	$out.push({factor: "Lead guide"; points: cs.AllocationService.me.leadAssigned($t.ID) ? 0 : 20; detail: cs.AllocationService.me.leadAssigned($t.ID) ? "A lead guide is allocated." : "No lead guide is allocated."})

	For each ($al; ds.Allocation.query("tripID = :1 and status = :2"; $t.ID; "assigned"))
		If ($al.guide.firstAidUntil<$t.endOn)
			$certificate+=($certificate="" ? "" : ", ")+$al.guide.name
		End if
	End for each
	$out.push({factor: "First-aid certificates"; points: ($certificate="") ? 0 : 15; detail: ($certificate="") ? "Every allocated guide is certified through the trip." : ("Certificate ends before the trip: "+$certificate+".")})

	$capacity:=$cap.groupCapacity($t.ID)
	$booked:=$cap.travellersBooked($t.ID)
	$out.push({factor: "Group size"; points: (($capacity>0) && ($booked>=(0.9*$capacity))) ? 5 : 0; detail: String($booked)+" travellers against guide capacity "+String($capacity)+"."})
	return $out

// The score (0 to 100), its level and a fingerprint of the facts behind it.
Function assess($tripID : Integer) : Object
	var $f : Collection:=This.factors($tripID)
	var $score : Real
	$score:=0
	var $item : Object
	var $level : Text
	For each ($item; $f)
		$score+=$item.points
	End for each
	If ($score>100)
		$score:=100
	End if
	Case of
		: ($score<20)
			$level:="Low"
		: ($score<40)
			$level:="Moderate"
		: ($score<60)
			$level:="High"
		Else
			$level:="Severe"
	End case
	return {factors: $f; score: $score; level: $level; fingerprint: JSON Stringify({factors: $f; score: $score; level: $level})}

Function issue($tripID : Integer) : Object
	return cs.Db.me.atomic(This; This._issue; [$tripID])

Function _issue($tripID : Integer) : Object
	var $db : cs.Db:=cs.Db.me
	var $a : Object:=This.assess($tripID)
	var $latest : 4D.Entity
	var $old : 4D.Entity
	var $r : 4D.Entity
	var $version : Integer
	$latest:=ds.RiskAssessment.query("tripID = :1 and status = :2"; $tripID; "issued").first()
	If (($latest#Null) && ($latest.fingerprint=$a.fingerprint))
		return {riskID: $latest.ID; existing: True; message: $latest.number+" already reflects these facts; nothing was issued."}
	End if
	$version:=ds.RiskAssessment.query("tripID = :1"; $tripID).length+1
	For each ($old; ds.RiskAssessment.query("tripID = :1 and status = :2"; $tripID; "issued"))
		$db.move($old; ["issued"]; "superseded"; "Replaced by version "+String($version))
	End for each
	$r:=$db.create("RiskAssessment"; {number: $db.nextNumber("RSK"); tripID: $tripID; version: $version; status: "issued"; issuedOn: cs.Clock.me.today(); score: $a.score; level: $a.level; fingerprint: $a.fingerprint; factors: {items: $a.factors; score: $a.score; level: $a.level}})
	$db.audit($r; "issued"; ""; "issued"; $a.level+" "+String($a.score))
	return {riskID: $r.ID; existing: False; message: $r.number+" issued: "+$a.level+" risk, score "+String($a.score)+"."}
