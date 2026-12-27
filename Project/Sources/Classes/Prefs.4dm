// User preferences. They live in the user's preferences folder, outside the business data, and a damaged file falls back to the defaults.
property file : 4D.File
property current : Object

// The preferences file defaults to the user's preferences folder; tests pass their own file.
Class constructor($file : 4D.File)
	This.file:=($file#Null) ? $file : Folder(fk user preferences folder).file("expedition-preferences.json")
	This.current:=This.defaults()
	This.load()

Function defaults() : Object
	return {appearance: "system"; startPanel: "dashboard"; accent: "#1F6F78"}

Function appearances() : Collection
	return ["system"; "light"; "dark"]

Function panels() : Collection
	return ["dashboard"; "trips"; "search"; "equipment"; "documents"; "analysis"; "tour"]

Function load()
	var $stored : Variant
	var $key : Text
	If (This.file.exists)
		Try
			$stored:=JSON Parse(This.file.getText())
			If (Value type($stored)=Is object)
				For each ($key; This.current)
					If (Value type($stored[$key])=Is text)
						This.current[$key]:=$stored[$key]
					End if
				End for each
			End if
		Catch
			This.current:=This.defaults()
		End try
	End if
	If (This.appearances().indexOf(This.current.appearance)<0)
		This.current.appearance:="system"
	End if
	If (This.panels().indexOf(This.current.startPanel)<0)
		This.current.startPanel:="dashboard"
	End if

Function save()
	This.file.parent.create()
	This.file.setText(JSON Stringify(This.current; *))

// The main window form for the appearance: the dark form, the light form, or the system appearance when the preference says so.
Function formName() : Text
	Case of
		: (This.current.appearance="dark")
			return "MainDark"
		: (This.current.appearance="light")
			return "Main"
		Else
			return (Get application color scheme="dark") ? "MainDark" : "Main"
	End case

// Sets one preference. Unknown names and values are refused, never stored.
Function set($key : Text; $value : Text) : Object
	var $ok : Boolean
	Case of
		: ($key="appearance")
			$ok:=This.appearances().indexOf($value)>=0
		: ($key="startPanel")
			$ok:=This.panels().indexOf($value)>=0
		: ($key="accent")
			$ok:=(Length($value)=7) && (Substring($value; 1; 1)="#")
		Else
			$ok:=False
	End case
	If (Not($ok))
		return {success: False; message: "The preference "+$key+" cannot be set to "+$value+"."}
	End if
	This.current[$key]:=$value
	This.save()
	return {success: True; message: "Saved."}
