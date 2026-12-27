//%attributes = {"invisible":true}
// Menu item Demonstration > Reset demonstration data. Replaces every record after a confirmation.
var $r : Object
CONFIRM("Replace all data with the demonstration data? Records you have added or changed will be lost.")
If (OK=1)
	$r:=cs.Seeder.me.reset()
	ALERT($r.success ? "The demonstration data has been restored." : String($r.message))
End if
