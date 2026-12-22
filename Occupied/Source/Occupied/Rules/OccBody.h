// The player's physical size and speed, in centimetres. Shared by the game and by the
// test that checks whether a room can actually be walked.
#pragma once

namespace OccRules
{
	namespace Body
	{
		constexpr double Radius = 30.0;
		constexpr double Height = 168.0;
		constexpr double EyeHeight = 157.0;
		constexpr double StepHeight = 22.0;

		// Design section 7. Brisk walk and crouch arrive with M1.
		constexpr double WalkSpeed = 180.0;
	}
}
