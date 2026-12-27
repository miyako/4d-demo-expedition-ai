// Creates the demonstration data in an empty data file and leaves other data alone.
// Then the main window opens, unless a headless run has asked for tests.
var $r : Object:=cs.Seeder.me.ensure()
If (Not($r.success))
	ALERT("The demonstration data could not be created. "+String($r.message))
Else
	If (Storage.run=Null)
		App_Open
	End if
End if
