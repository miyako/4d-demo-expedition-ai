//%attributes = {}
// Opens the main window in the form that matches the appearance preference, or brings it back.
var $w : Integer
var $form : Text:=cs.Prefs.new().formName()
If ((Storage.main#Null) && (Window kind(Storage.main.window)#0))
	BRING TO FRONT(Window process(Storage.main.window))
Else
	SET MENU BAR(1)
	$w:=Open form window($form; Plain form window; Horizontally centered; Vertically centered)
	Use (Storage)
		Storage.main:=New shared object("window"; $w; "form"; $form)
	End use
	DIALOG($form; {}; *)
End if
