// Address search with OpenStreetMap Nominatim (© OpenStreetMap contributors, ODbL). No key.
// Answers are cached in Place, with their provenance.
singleton Class constructor()

Function encode($t : Text) : Text
	var $i : Integer
	var $code : Integer
	var $out; $ch : Text
	For ($i; 1; Length($t))
		$ch:=$t[[$i]]
		$code:=Character code($ch)
		Case of
			: ((($code>=48) && ($code<=57)) || (($code>=65) && ($code<=90)) || (($code>=97) && ($code<=122)))
				$out+=$ch
			: ($code<128)
				$out+="%"+This.hex($code)
			: ($code<2048)
				$out+="%"+This.hex(192+($code\64))+"%"+This.hex(128+($code%64))
			Else
				$out+="%"+This.hex(224+($code\4096))+"%"+This.hex(128+(($code\64)%64))+"%"+This.hex(128+($code%64))
		End case
	End for
	return $out

Function hex($n : Integer) : Text
	var $d : Text:="0123456789ABCDEF"
	return $d[[($n\16)+1]]+$d[[($n%16)+1]]

Function search($query : Text) : Object
	var $r : Object
	var $found : Collection
	If (Length($query)<4)
		return {success: False; message: "Enter a street and a town."; results: []}
	End if
	$r:=cs.Http.new().getJSON("nominatim"; "https://nominatim.openstreetmap.org/search?format=jsonv2&addressdetails=1&limit=5&q="+This.encode($query))
	If (Not($r.success))
		return {success: False; message: $r.message; results: []}
	End if
	Try
		$found:=This.parse($r.body)
	Catch
		return {success: False; message: cs.Db.me.why(); results: []}
	End try
	If ($found.length>0)
		This.remember($query; $found[0])
	End if
	$r.results:=$found
	$r.message:=($found.length=0) ? "OpenStreetMap does not know this place." : (String($found.length)+" match(es) from OpenStreetMap.")
	return $r

// Turns a Nominatim answer into places. Anything that is not a valid coordinate is refused, never guessed.
Function parse($json : Variant) : Collection
	var $out : Collection:=[]
	var $o; $a : Object
	var $lat; $lon : Real
	cs.Db.me.require(Value type($json)=Is collection; "Unexpected answer from the address service.")
	For each ($o; $json)
		cs.Db.me.require(Value type($o.lat)=Is text; "A place has no latitude.")
		cs.Db.me.require(Value type($o.lon)=Is text; "A place has no longitude.")
		$lat:=Num(String($o.lat); ".")
		$lon:=Num(String($o.lon); ".")
		If ((Abs($lat)<=90) && (Abs($lon)<=180) && (Value type($o.display_name)=Is text))
			$a:={}
			If ($o.address#Null)
				$a:=$o.address
			End if
			$out.push({label: $o.display_name; latitude: $lat; longitude: $lon; road: (($a.road#Null) ? $a.road : ""); city: (($a.city#Null) ? $a.city : (($a.town#Null) ? $a.town : (($a.village#Null) ? $a.village : ""))); postcode: (($a.postcode#Null) ? String($a.postcode) : ""); countryCode: (($a.country_code#Null) ? Uppercase(String($a.country_code)) : "")})
		End if
	End for each
	return $out

Function remember($query : Text; $place : Object)
	var $p : 4D.Entity:=ds.Place.query("queryText = :1"; $query).first()
	If ($p=Null)
		$p:=ds.Place.new()
		$p.queryText:=$query
	End if
	$p.label:=$place.label
	$p.latitude:=$place.latitude
	$p.longitude:=$place.longitude
	$p.countryCode:=$place.countryCode
	$p.source:="OpenStreetMap Nominatim"
	$p.fetchedAt:=cs.Fmt.me.iso(cs.Clock.me.today())
	cs.Db.me.save($p)
