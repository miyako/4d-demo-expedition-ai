// Climate from Open-Meteo (free, no key). The historical daily archive is averaged into twelve months per destination.
// The aggregates are a cache: a risk briefing keeps the figures it used, so a refresh never changes an issued briefing.
singleton Class constructor()

Function archiveUrl($lat : Real; $lon : Real) : Text
	return "https://archive-api.open-meteo.com/v1/archive?latitude="+String($lat; "###0.0000")+"&longitude="+String($lon; "###0.0000")+"&start_date=2021-01-01&end_date=2025-12-31&daily=temperature_2m_mean,temperature_2m_min,precipitation_sum&timezone=UTC"

// Reads the daily arrays of an archive answer. Every day must be complete; a damaged answer is refused.
Function parseDaily($json : Variant) : Collection
	var $daily : Object
	var $out : Collection:=[]
	var $times; $means; $mins; $rain : Collection
	var $i; $n : Integer
	var $day : Date
	cs.Db.me.require(Value type($json)=Is object; "Unexpected answer from the climate service.")
	$daily:=$json.daily
	cs.Db.me.require($daily#Null; "The climate answer has no daily values.")
	$times:=$daily.time
	$means:=$daily.temperature_2m_mean
	$mins:=$daily.temperature_2m_min
	$rain:=$daily.precipitation_sum
	cs.Db.me.require(($times#Null) && ($means#Null) && ($mins#Null) && ($rain#Null); "The climate answer is incomplete.")
	$n:=$times.length
	cs.Db.me.require(($means.length=$n) && ($mins.length=$n) && ($rain.length=$n); "The climate answer has arrays of different lengths.")
	For ($i; 0; $n-1)
		$day:=cs.Fmt.me.asDate($times[$i])
		cs.Db.me.require($day#!00-00-00!; "A climate day has no valid date.")
		$out.push({date: $day; mean: This._value($means[$i]; "mean temperature"); min: This._value($mins[$i]; "minimum temperature"); precip: This._value($rain[$i]; "precipitation")})
	End for
	return $out

Function _value($v : Variant; $what : Text) : Real
	var $x : Real
	cs.Db.me.require(Value type($v)=Is real; "A climate day has no "+$what+".")
	$x:=$v
	return $x

// Averages the days into one row per calendar month, over all the years of the archive.
Function climate($days : Collection) : Collection
	var $out : Collection:=[]
	var $m; $count : Integer
	var $day : Object
	var $sumMean; $sumPrecip; $minTemp; $rainDays : Real
	var $years : Collection
	For ($m; 1; 12)
		$sumMean:=0
		$sumPrecip:=0
		$minTemp:=999
		$rainDays:=0
		$count:=0
		$years:=[]
		For each ($day; $days)
			If (Month of($day.date)=$m)
				$count+=1
				$sumMean+=$day.mean
				If ($day.min<$minTemp)
					$minTemp:=$day.min
				End if
				$sumPrecip+=$day.precip
				If ($day.precip>=1)
					$rainDays+=1
				End if
				If ($years.indexOf(Year of($day.date))<0)
					$years.push(Year of($day.date))
				End if
			End if
		End for each
		cs.Db.me.require($count>0; "No climate day for month "+String($m))
		$out.push({month: String($m; "00"); meanTempC: Round($sumMean/$count; 1); minTempC: Round($minTemp; 1); precipMm: Round($sumPrecip/$years.length; 1); rainDays: Round($rainDays/$years.length; 0); years: $years.length})
	End for
	return $out

// Stores the monthly figures of one destination. An existing month is updated in place.
Function store($destinationID : Integer; $months : Collection; $source : Text; $fetchedAt : Text) : Object
	return cs.Db.me.atomic(This; This._store; [$destinationID; $months; $source; $fetchedAt])

Function _store($destinationID : Integer; $months : Collection; $source : Text; $fetchedAt : Text) : Object
	var $m : Object
	var $row : 4D.Entity
	var $key : Text
	cs.Db.me.require(ds.Destination.get($destinationID)#Null; "Choose a destination.")
	For each ($m; $months)
		$key:=String($destinationID)+"|"+$m.month
		$row:=ds.ClimateMonth.query("dedupeKey = :1"; $key).first()
		If ($row=Null)
			$row:=ds.ClimateMonth.new()
			$row.dedupeKey:=$key
			$row.destinationID:=$destinationID
			$row.month:=$m.month
		End if
		$row.meanTempC:=$m.meanTempC
		$row.minTempC:=$m.minTempC
		$row.precipMm:=$m.precipMm
		$row.rainDays:=$m.rainDays
		$row.years:=$m.years
		$row.source:=$source
		$row.fetchedAt:=$fetchedAt
		cs.Db.me.save($row)
	End for each
	return {success: True; message: String($months.length)+" months stored."}

// Asks Open-Meteo over the network for one destination and stores the answer.
Function refresh($destinationID : Integer) : Object
	var $d : 4D.Entity:=ds.Destination.get($destinationID)
	var $r : Object
	var $months : Collection
	cs.Db.me.require($d#Null; "Choose a destination.")
	$r:=cs.Http.new().getJSON("open-meteo"; This.archiveUrl($d.latitude; $d.longitude))
	If (Not($r.success))
		return {success: False; message: $r.message}
	End if
	Try
		$months:=This.climate(This.parseDaily($r.body))
	Catch
		return {success: False; message: cs.Db.me.why()}
	End try
	return This.store($destinationID; $months; "Open-Meteo historical archive, 2021 to 2025"; cs.Fmt.me.iso(cs.Clock.me.today()))
