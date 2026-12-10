--!strict
-- Inputs that can come from either the keyboard or the on-screen touch buttons
-- (see TouchControls). Kept dependency-free so any client module can read it.

local InputState = {
	Sprint = false, -- RUN button held
	Breath = false, -- HOLD button held during the hold-your-breath prompt
}

local look = Vector2.zero

-- Touch drags to look around, in pixels; the camera takes them once per frame.
function InputState.AddLook(delta: Vector2)
	look += delta
end

function InputState.TakeLook(): Vector2
	local d = look
	look = Vector2.zero
	return d
end

return InputState
