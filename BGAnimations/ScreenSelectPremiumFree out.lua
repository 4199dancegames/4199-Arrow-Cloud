-- Stay long enough for the start sound to be heard.  It stops when the screen closes.
return Def.Actor{
	StartTransitioningCommand=function(self)
		self:sleep(0.9)
	end
}
