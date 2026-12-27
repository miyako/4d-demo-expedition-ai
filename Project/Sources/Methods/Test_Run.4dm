//%attributes = {"invisible":true}
// Headless entry point of the automated tests, see tools/test.sh. The demonstration data is created first.
// With --user-param=reopen it runs on the same data file again, without creating anything, and compares the data with the first run.
ON ERR CALL("Test_Error"; ek global)
var $suite : cs.TestSuite
var $lines : Collection
var $l : Text
var $bad : Integer
var $seed : Object
var $mode : Text
var $n : Real
var $before : Text
Use (Storage)
	Storage.run:=New shared object("mode"; "test"; "exports"; "/PACKAGE/validation-out/tests/exports")
End use
Folder(Storage.run.exports).create()
$n:=Get database parameter(User param value; $mode)
$suite:=cs.TestSuite.new()
If ($mode="reopen")
	$before:=File("/PACKAGE/validation-out/tests/fingerprint.txt").getText()
	$suite.group:="reopen"
	$suite.ok("the data file reopens with the figures the first run left"; $before=$suite._fingerprint(); "before "+$before+" now "+$suite._fingerprint())
	$suite.ok("reopening does not create demonstration data again"; cs.Seeder.me.ensure().seeded=False; "")
	File("/PACKAGE/validation-out/tests/reopen.txt").setText($suite.lines.join("\n")+"\n")
	QUIT 4D
End if
$seed:=cs.Seeder.me.ensure()
$suite.group:="start"
$suite.ok("a fresh data file receives the demonstration data"; $seed.success && $seed.seeded; String($seed.message)+" "+String($seed.where))
$lines:=$suite.run()
For each ($l; $lines)
	$bad+=Position("FAIL"; $l)=1 ? 1 : 0
End for each
$lines.push("TOTAL "+String($lines.length)+" failed "+String($bad))
File("/PACKAGE/validation-out/tests/results.txt").setText($lines.join("\n")+"\n")
File("/PACKAGE/validation-out/tests/fingerprint.txt").setText($suite._fingerprint())
QUIT 4D
