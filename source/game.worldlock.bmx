SuperStrict
Import Brl.Threads

'Lock of the game data ("world"): the main thread holds it while it runs
'the game (logic, events, rendering). An AI thread takes it for the events
'it handles, so it only gets it while the main thread waits for the AIs
'(TAiBase.WaitForIdle). Game and AI never change game data at the same
'time (crashes in AI threads: caches, room occupants, programme lists
'changed by the main thread while Lua read them).
'The mutex is recursive (brl.threads).
Type TWorldLock
	Global _mutex:TMutex = CreateMutex()
	Global _owner:TThread
	Global _depth:Int


	Function Enter()
		LockMutex(_mutex)
		_owner = CurrentThread()
		_depth :+ 1
	End Function


	Function Leave()
		If _owner <> CurrentThread() Then Return
		_depth :- 1
		If _depth <= 0
			_depth = 0
			_owner = Null
		EndIf
		UnlockMutex(_mutex)
	End Function


	'whether the calling thread holds the lock (then it may change game
	'data and build caches like the main thread)
	Function HeldByCurrentThread:Int()
		Return _owner And _owner = CurrentThread()
	End Function


	'releases the lock completely if the calling thread holds it (to wait
	'for other threads); returns the depth to give to Resume()
	Function Suspend:Int()
		If Not HeldByCurrentThread() Then Return 0
		Local depth:Int = _depth
		_depth = 0
		_owner = Null
		For Local i:Int = 0 Until depth
			UnlockMutex(_mutex)
		Next
		Return depth
	End Function


	Function Resume(depth:Int)
		If depth <= 0 Then Return
		For Local i:Int = 0 Until depth
			LockMutex(_mutex)
		Next
		_owner = CurrentThread()
		_depth = depth
	End Function
End Type
