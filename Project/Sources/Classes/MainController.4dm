// The main window: shows one panel at a time, binds the views to the lists and runs the actions.
// Business rules stay in the services; every result is shown as its message, and a refusal is shown as an alert.
Class constructor()

Function handle($event : Object)
	Case of
		: ($event.code=On Load)
			This.onLoad()
		: ($event.code=On Clicked)
			This.onClick($event.objectName)
		: ($event.code=On Selection Change)
			This.onSelection($event.objectName)
		: ($event.code=On Double Clicked)
			This.onClick($event.objectName)
	End case

Function onLoad()
	var $prefs : cs.Prefs:=cs.Prefs.new()
	Form.tourIndex:=1
	This.refresh()
	This.show($prefs.current.startPanel)
	If ($prefs.current.startPanel="tour")
		This.showStep()
	End if

// Shows one panel. The objects of a panel are named p_<prefix>_..., so one name pattern (with @) shows or hides them all.
Function show($panel : Text)
	var $prefix : Text
	var $p : Text
	Case of
		: ($panel="dashboard")
			$prefix:="dash"
		: ($panel="trips")
			$prefix:="trips"
		: ($panel="search")
			$prefix:="search"
		: ($panel="equipment")
			$prefix:="stock"
		: ($panel="tour")
			$prefix:="tour"
		: ($panel="analysis")
			$prefix:="analysis"
		Else
			$prefix:="docs"
	End case
	For each ($p; ["dash"; "trips"; "search"; "stock"; "docs"; "tour"; "analysis"])
		OBJECT SET VISIBLE(*; "p_"+$p+"_@"; $p=$prefix)
	End for each
	Form.message:=""

// Reloads every list and figure from the data.
Function refresh()
	var $k : Integer
	var $kpis : Collection:=cs.Views.me.kpis()
	var $tripID : Integer:=This.tripID()
	For ($k; 0; 3)
		Form["kpi"+String($k)]:=$kpis[$k].value
		Form["lab"+String($k)]:=$kpis[$k].label
	End for
	Form.p_dash_departuresRows:=cs.Views.me.departures()
	Form.p_dash_alertsRows:=cs.Views.me.alerts()
	Form.p_trips_listRows:=cs.Views.me.trips()
	Form.p_stock_listRows:=cs.Views.me.stock()
	Form.p_analysis_destRows:=cs.Views.me.byDestination()
	Form.p_analysis_monthRows:=cs.Views.me.byMonth()
	Form.p_docs_listRows:=cs.Views.me.documents()
	This.refreshTrip()

Function refreshTrip()
	var $tripID : Integer:=This.tripID()
	Form.tripDetail:=cs.Views.me.tripDetail($tripID)
	Form.p_trips_bookingsRows:=($tripID>0) ? cs.Views.me.bookings($tripID) : []

Function onSelection($name : Text)
	Case of
		: ($name="p_trips_list")
			This.refreshTrip()
	End case

Function onClick($name : Text)
	Case of
		: ($name="nav_dash")
			This.show("dashboard")
		: ($name="nav_trips")
			This.show("trips")
		: ($name="nav_search")
			This.show("search")
		: ($name="nav_stock")
			This.show("equipment")
		: ($name="nav_docs")
			This.show("documents")
		: ($name="nav_tour")
			This.show("tour")
			This.showStep()
		: ($name="nav_analysis")
			This.show("analysis")
		: ($name="p_tour_prev")
			Form.tourIndex:=Form.tourIndex-1
			This.showStep()
		: ($name="p_tour_next")
			Form.tourIndex:=Form.tourIndex+1
			This.showStep()
		: ($name="p_tour_do")
			This.doStep()
		: ($name="p_trips_open")
			This.act(cs.TripService.me.openSales(This.tripID()))
		: ($name="p_trips_confirm")
			This.act(cs.TripService.me.confirm(This.tripID()))
		: ($name="p_trips_start")
			This.act(cs.TripService.me.startTrip(This.tripID()))
		: ($name="p_trips_complete")
			This.act(cs.TripService.me.complete(This.tripID()))
		: ($name="p_trips_cancel")
			This.cancelTrip()
		: ($name="p_trips_book")
			This.book()
		: ($name="p_trips_pay")
			This.pay()
		: ($name="p_trips_risk")
			This.act(cs.RiskService.me.issue(This.tripID()))
		: ($name="p_trips_dossier")
			This.document("dossier")
		: ($name="p_trips_statement")
			This.document("statement")
		: ($name="p_search_go")
			This.search()
		: ($name="p_search_export")
			This.exportSearch()
		: ($name="p_stock_receive")
			This.receive()
		: ($name="p_stock_issue")
			This.issue()
		: ($name="p_stock_return")
			This.giveBack()
		: ($name="p_docs_show")
			This.showDocument()
		: ($name="p_docs_reprint")
			This.reprint()
	End case
	This.refresh()

// Shows the title and text of the current tour step.
Function showStep()
	var $steps : Collection:=cs.Tour.me.steps()
	var $i : Integer:=Form.tourIndex
	If ($i<1)
		$i:=1
	End if
	If ($i>$steps.length)
		$i:=$steps.length
	End if
	Form.tourIndex:=$i
	Form.tourPos:="Step "+String($i)+" of "+String($steps.length)
	Form.tourTitle:=$steps[$i-1].title
	Form.tourText:=$steps[$i-1].text
	Form.tourResult:=""

// Runs the current step. Refusals are the expected result of some steps; the result says whether it was as the tour expects.
Function doStep()
	var $r : Object
	var $row : Object
	$r:=cs.Tour.me.run(Form.tourIndex; This.documentsFolder())
	Form.tourResult:=($r.success ? "Done. " : "Refused. ")+$r.message+Char(13)+((($r.success) = ($r.expectation="done")) ? "This is what the step shows." : "This step did not behave as the tour expects.")
	If ($r.panel#"")
		This.show($r.panel)
	End if
	If ($r.trip#"")
		For each ($row; Form.p_trips_listRows)
			If ($row.number=$r.trip)
				Form.p_trips_listItem:=$row
			End if
		End for each
		This.refreshTrip()
	End if

// The trip chosen in the list, or 0.
Function tripID() : Integer
	var $item : Object:=Form.p_trips_listItem
	return ($item=Null) ? 0 : $item.id

Function bookingID() : Integer
	var $item : Object:=Form.p_trips_bookingsItem
	return ($item=Null) ? 0 : $item.id

// Shows the result of a service call: its message when it succeeded, an alert with the reason when it was refused.
Function act($r : Object)
	If ($r.success)
		Form.message:=String($r.message)
	Else
		ALERT(String($r.message))
	End if

Function needTrip() : Boolean
	If (This.tripID()=0)
		Form.message:="Choose a trip in the list first."
		return False
	End if
	return True

Function cancelTrip()
	var $reason : Text
	If (Not(This.needTrip()))
		return
	End if
	$reason:=Request("Why is the trip cancelled? Travellers are refunded in full."; "")
	If (OK=1)
		This.act(cs.TripService.me.cancel(This.tripID(); $reason))
	End if

Function book()
	var $code : Text
	var $p : 4D.Entity
	If (Not(This.needTrip()))
		return
	End if
	$code:=Request("Traveller code, for example TRV-001:"; "TRV-")
	If (OK=1)
		$p:=ds.Traveller.query("code = :1"; $code).first()
		If ($p=Null)
			ALERT("No traveller has the code "+$code+".")
		Else
			This.act(cs.BookingService.me.book(This.tripID(); $p.ID))
		End if
	End if

Function pay()
	var $bookingID : Integer:=This.bookingID()
	var $amount : Text
	var $reference : Text
	var $b : 4D.Entity
	If ($bookingID=0)
		Form.message:="Choose a booking in the list first."
		return
	End if
	$b:=ds.Booking.get($bookingID)
	$amount:=Request("Amount received in EUR, up to "+String(cs.BookingService.me.balance($bookingID))+":"; "")
	If (OK=1)
		$reference:=Request("Payment reference, for example a bank transfer number:"; $b.number+"-"+String(Current time; HH MM SS))
		If (OK=1)
			This.act(cs.BookingService.me.pay($bookingID; Num($amount); "bank transfer"; $reference))
		End if
	End if

// Issues the dossier or the statement of the chosen booking into the documents folder, and shows where it was written.
Function document($kind : Text)
	var $bookingID : Integer:=This.bookingID()
	var $r : Object
	If ($bookingID=0)
		Form.message:="Choose a booking in the list first."
		return
	End if
	$r:=cs.DocumentService.me.issue($kind; $bookingID; This.documentsFolder())
	This.act($r)
	If ($r.success)
		SHOW ON DISK($r.file.platformPath)
	End if

Function documentsFolder() : 4D.Folder
	return Folder(fk documents folder).folder("Expedition")

Function search()
	var $q : Object:={text: String(Form.p_search_text); type: String(Form.p_search_type); status: String(Form.p_search_status); from: !00-00-00!; to: !00-00-00!; min: 0; max: 0}
	If (Length(String(Form.p_search_from))=10)
		$q.from:=cs.Fmt.me.fromIso(String(Form.p_search_from))
	End if
	If (Length(String(Form.p_search_to))=10)
		$q.to:=cs.Fmt.me.fromIso(String(Form.p_search_to))
	End if
	If (Length(String(Form.p_search_min))>0)
		$q.min:=Num(String(Form.p_search_min))
	End if
	If (Length(String(Form.p_search_max))>0)
		$q.max:=Num(String(Form.p_search_max))
	End if
	Form.p_search_resultsRows:=cs.Views.me.search($q)
	Form.message:=String(Form.p_search_resultsRows.length)+" result(s)."

Function exportSearch()
	var $file : 4D.File:=This.documentsFolder().file("search.csv")
	var $rows : Collection:=Form.p_search_resultsRows
	If ($rows=Null)
		Form.message:="Search first, then export."
		return
	End if
	var $collected : Collection:=[]
	var $r : Object
	For each ($r; $rows)
		$collected.push($r.row)
	End for each
	This.act(cs.SearchService.me.export($collected; $file))
	SHOW ON DISK($file.platformPath)

Function receive()
	var $code : Text
	var $qty : Text
	$code:=Request("Equipment code, for example EQP-KAY:"; "EQP-")
	If (OK=1)
		$qty:=Request("Quantity received:"; "1")
		If (OK=1)
			This.act(cs.EquipmentService.me.receive(This.equipmentID($code); Num($qty)))
		End if
	End if

Function issue()
	var $trip : 4D.Entity
	var $code : Text
	var $qty : Text
	$trip:=This.tripByNumber(Request("Trip number, for example TRP-2027-0001:"; "TRP-"))
	If ($trip=Null)
		Form.message:="No trip has that number."
		return
	End if
	$code:=Request("Equipment code:"; "EQP-")
	If (OK=1)
		$qty:=Request("Quantity to take out:"; "1")
		If (OK=1)
			This.act(cs.EquipmentService.me.issue($trip.ID; This.equipmentID($code); Num($qty)))
		End if
	End if

Function giveBack()
	var $trip : 4D.Entity
	var $code : Text
	var $qty : Text
	$trip:=This.tripByNumber(Request("Trip number the items come back from:"; "TRP-"))
	If ($trip=Null)
		Form.message:="No trip has that number."
		return
	End if
	$code:=Request("Equipment code:"; "EQP-")
	If (OK=1)
		$qty:=Request("Quantity returned:"; "1")
		If (OK=1)
			This.act(cs.EquipmentService.me.giveBack($trip.ID; This.equipmentID($code); Num($qty)))
		End if
	End if

Function equipmentID($code : Text) : Integer
	var $e : 4D.Entity:=ds.Equipment.query("code = :1"; $code).first()
	return ($e=Null) ? 0 : $e.ID

Function tripByNumber($number : Text) : 4D.Entity
	return ds.Trip.query("number = :1"; $number).first()

Function showDocument()
	var $item : Object:=Form.p_docs_listItem
	If (($item=Null) || (Length(String($item.file))=0))
		Form.message:="Choose a document in the list first."
		return
	End if
	SHOW ON DISK($item.file)

// Issues the same document again. Unchanged content is recognised, so the existing version is written out again.
Function reprint()
	var $item : Object:=Form.p_docs_listItem
	var $r : Object
	If ($item=Null)
		Form.message:="Choose a document in the list first."
		return
	End if
	$r:=cs.DocumentService.me.issue($item.kind; $item.refID; This.documentsFolder())
	This.act($r)
