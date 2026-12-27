// Dates, money and percentages, formatted in one place for the whole application.
singleton Class constructor()

// ISO date text, YYYY-MM-DD. Empty for a null date.
Function iso($d : Date) : Text
	If ($d=!00-00-00!)
		return ""
	End if
	return String(Year of($d); "0000")+"-"+String(Month of($d); "00")+"-"+String(Day of($d); "00")

Function fromIso($t : Text) : Date
	If (Length($t)<10)
		return !00-00-00!
	End if
	return Date(Substring($t; 1; 4)+"-"+Substring($t; 6; 2)+"-"+Substring($t; 9; 2))

// A date from JSON: an ISO text (YYYY-MM-DD), or a value that JSON Parse has already read as a date. Anything else is the null date.
Function asDate($v : Variant) : Date
	var $d : Date
	If (Value type($v)=Is date)
		$d:=$v
		return $d
	End if
	If ((Value type($v)=Is text) && (Length($v)=10))
		return This.fromIso(String($v))
	End if
	return !00-00-00!

// A day as a reader sees it, for example 15 Dec 2026.
Function day($d : Date) : Text
	If ($d=!00-00-00!)
		return "—"
	End if
	return String(Day of($d))+" "+This.monthName(Month of($d))+" "+String(Year of($d))

Function monthName($m : Integer) : Text
	return ["Jan"; "Feb"; "Mar"; "Apr"; "May"; "Jun"; "Jul"; "Aug"; "Sep"; "Oct"; "Nov"; "Dec"][$m-1]

// Euro amount with two decimals, for example EUR 1,234.50.
Function money($amount : Real) : Text
	return "EUR "+String(Round($amount; 2); "###,##0.00")

// Percentage with one decimal, for example 12.5 %.
Function pct($value : Real) : Text
	return String(Round($value; 1); "##0.0")+" %"
