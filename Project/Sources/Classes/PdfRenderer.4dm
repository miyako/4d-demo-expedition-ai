// Lays a document snapshot out on A4 with the print forms of tools/build_forms.py (Doc_*) and writes a PDF with native printing.
Class constructor()

// The print form and height of each block type. The heights are those of the forms in Project/Sources/Forms.
Function spec($b : Object) : Object
	var $map : Object:={break: {form: ""; height: 0}; h: {form: "Doc_H"; height: 32}; p2: {form: "Doc_P2"; height: 28}; p4: {form: "Doc_P4"; height: 52}; kpi: {form: "Doc_KPI"; height: 62}; kv: {form: "Doc_KV"; height: 17}; head: {form: "Doc_Head"; height: 21}; row: {form: "Doc_Row"; height: 17}; total: {form: "Doc_Total"; height: 20}; head3: {form: "Doc_Head3"; height: 21}; row3: {form: "Doc_Row3"; height: 17}}
	cs.Db.me.require($map[$b.t]#Null; "Unknown block type "+String($b.t)+".")
	return $map[$b.t]

// The values a block prints: table cells, key figures, or the block's own fields.
Function data($b : Object) : Object
	var $d : Object:={}
	var $i : Integer
	Case of
		: ($b.cols#Null)
			For ($i; 0; $b.cols.length-1)
				$d["c"+String($i)]:=$b.cols[$i]
			End for
		: ($b.items#Null)
			For ($i; 0; $b.items.length-1)
				$d["l"+String($i)]:=$b.items[$i].label
				$d["v"+String($i)]:=$b.items[$i].value
			End for
		Else
			$d:=OB Copy($b)
	End case
	return $d

// Splits blocks into pages. A heading stays with what follows; a table's heading repeats on every page.
Function paginate($blocks : Collection; $first : Integer; $next : Integer) : Collection
	var $pages : Collection:=[]
	var $page : Collection:=[]
	var $b; $head; $after : Object
	var $i; $used; $need; $room : Integer
	$room:=$first
	For ($i; 0; $blocks.length-1)
		$b:=$blocks[$i]
		$need:=This.spec($b).height
		If (($b.t="h") && ($i<($blocks.length-1)))
			$after:=$blocks[$i+1]
			$need+=This.spec($after).height
			If (($after.t="head") || ($after.t="head3"))
				$need+=34
			End if
		End if
		If ((($b.t="break") || (($used+$need)>$room)) && ($page.length>0))
			$pages.push($page)
			$page:=[]
			$used:=0
			$room:=$next
			If (($head#Null) && (($b.t="row") || ($b.t="row3") || ($b.t="total")))
				$page.push($head)
				$used:=This.spec($head).height
			End if
		End if
		If (($b.t="head") || ($b.t="head3"))
			$head:=$b
		End if
		If ($b.t#"break")
			$page.push($b)
		End if
		$used+=This.spec($b).height
	End for
	If ($page.length>0)
		$pages.push($page)
	End if
	return $pages

// Writes the PDF. $meta holds number, issuedOn, version and footer. Native printing is used, so the pages are the print forms.
Function render($snap : Object; $file : 4D.File; $meta : Object) : Object
	var $pages : Collection
	var $n; $used; $room : Integer
	var $b : Object
	var $printed : Integer
	var $head : Object
	Try
		$file.parent.create()
		If ($file.exists)
			$file.delete()
		End if
		$pages:=This.paginate($snap.blocks; 618; 702)
		SET PRINT OPTION(Paper option; "A4")
		SET PRINT OPTION(Orientation option; 1)
		SET PRINT OPTION(Destination option; 3; $file.platformPath)
		OPEN PRINTING JOB
		If (OK=0)
			return {success: False; message: "The print job could not start."}
		End if
		$head:={title: $snap.title; subtitle: $snap.subtitle; party: $snap.party; number: $meta.number+(($snap.reference=Null) ? "" : ("  /  "+$snap.reference)); issued: "Issued "+cs.Fmt.me.day($meta.issuedOn)+", version "+String($meta.version)}
		For ($n; 0; $pages.length-1)
			$room:=($n=0) ? 618 : 702
			If ($n=0)
				$printed:=Print form("Doc_First"; $head; Form detail)
			Else
				$printed:=Print form("Doc_Next"; $head; Form detail)
			End if
			$used:=0
			For each ($b; $pages[$n])
				$printed:=Print form(This.spec($b).form; This.data($b); Form detail)
				$used+=This.spec($b).height
			End for each
			If ($used<$room)
				$printed:=Print form("Doc_Space"; {}; 0; $room-$used)
			End if
			$printed:=Print form("Doc_Foot"; {left: $meta.footer; right: "Page "+String($n+1)+" of "+String($pages.length)}; Form detail)
			If ($n<($pages.length-1))
				PAGE BREAK(>)
			End if
		End for
		CLOSE PRINTING JOB
	Catch
		return {success: False; message: cs.Db.me.why()}
	End try
	return {success: $file.exists; file: $file; pages: $pages.length; message: ($file.exists) ? ("Saved as "+$file.name+".") : "No file was written."}
