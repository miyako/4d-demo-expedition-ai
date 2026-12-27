// The working date. A data file keeps its own working date (AppMeta "workingDate"), so that the demonstration
// is told "as of" one day; "system" follows the computer's date. Tests move the clock with pretend() and release it.
property fixed : Date

singleton Class constructor()
	This.fixed:=!00-00-00!

Function today() : Date
	var $m : 4D.Entity
	If (This.fixed#!00-00-00!)
		return This.fixed
	End if
	$m:=ds.AppMeta.query("metaKey = :1"; "workingDate").first()
	If (($m#Null) && ($m.metaValue#"system") && ($m.metaValue#""))
		return cs.Fmt.me.fromIso($m.metaValue)
	End if
	return Current date

Function pretend($d : Date)
	This.fixed:=$d

Function release()
	This.fixed:=!00-00-00!

// Stores the working date of the data file: an ISO day, or "system" for the computer's date.
Function setWorkingDate($value : Text)
	var $m : 4D.Entity:=ds.AppMeta.query("metaKey = :1"; "workingDate").first()
	If ($m=Null)
		$m:=ds.AppMeta.new()
		$m.metaKey:="workingDate"
	End if
	$m.metaValue:=$value
	cs.Db.me.save($m)
