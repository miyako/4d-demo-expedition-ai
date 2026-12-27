// Public holidays from Nager.Date (free, no key). Permit lead times skip the days listed here.
// A country without a calendar is reported as such: nothing is guessed.
singleton Class constructor()

Function url($country : Text; $year : Integer) : Text
	return "https://date.nager.at/api/v3/PublicHolidays/"+String($year)+"/"+$country

Function parse($json : Variant) : Collection
	var $out : Collection:=[]
	var $h : Object
	var $day : Date
	cs.Db.me.require(Value type($json)=Is collection; "Unexpected answer from the holiday service.")
	For each ($h; $json)
		$day:=cs.Fmt.me.asDate($h.date)
		cs.Db.me.require($day#!00-00-00!; "A holiday has no valid date.")
		cs.Db.me.require((Value type($h.name)=Is text) && ($h.name#""); "A holiday has no name.")
		cs.Db.me.require((Value type($h.countryCode)=Is text) && (Length($h.countryCode)=2); "A holiday has no country code.")
		$out.push({date: $day; name: $h.name; countryCode: $h.countryCode})
	End for each
	return $out

Function store($json : Variant; $country : Text; $source : Text; $fetchedAt : Text) : Object
	return cs.Db.me.atomic(This; This._store; [$json; $country; $source; $fetchedAt])

Function _store($json : Variant; $country : Text; $source : Text; $fetchedAt : Text) : Object
	var $items : Collection:=This.parse($json)
	var $h : Object
	var $row : 4D.Entity
	var $key : Text
	For each ($h; $items)
		$key:=$h.countryCode+"|"+cs.Fmt.me.iso($h.date)
		$row:=ds.PublicHoliday.query("dedupeKey = :1"; $key).first()
		If ($row=Null)
			$row:=ds.PublicHoliday.new()
			$row.dedupeKey:=$key
			$row.countryCode:=$h.countryCode
			$row.date:=$h.date
		End if
		$row.name:=$h.name
		$row.source:=$source
		$row.fetchedAt:=$fetchedAt
		cs.Db.me.save($row)
	End for each
	return {success: True; message: String($items.length)+" holidays stored for "+$country+"."}

Function refresh($country : Text; $year : Integer) : Object
	var $r : Object
	$r:=cs.Http.new().getJSON("nager.date"; This.url($country; $year))
	If (Not($r.success))
		If ($r.status=204)
			return {success: False; message: "Nager.Date has no public-holiday calendar for "+$country+"; permit lead times count weekends only."}
		End if
		return {success: False; message: $r.message}
	End if
	return This.store($r.body; $country; "Nager.Date"; cs.Fmt.me.iso(cs.Clock.me.today()))

Function isHoliday($country : Text; $day : Date) : Boolean
	return ds.PublicHoliday.query("countryCode = :1 and date = :2"; $country; $day).length>0

Function calendarKnown($country : Text) : Boolean
	return ds.PublicHoliday.query("countryCode = :1"; $country).length>0
