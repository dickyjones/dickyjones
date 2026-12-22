#pragma once

#include "CoreMinimal.h"
#include "Widgets/DeclarativeSyntaxSupport.h"
#include "Widgets/SCompoundWidget.h"

/** Placeholder start and pause menu. The real menus are objects in the world (design section 14). */
class SOccMenu : public SCompoundWidget
{
public:
	SLATE_BEGIN_ARGS(SOccMenu) {}
		SLATE_EVENT(FSimpleDelegate, OnWalk)
		SLATE_EVENT(FSimpleDelegate, OnQuit)
	SLATE_END_ARGS()

	void Construct(const FArguments& InArgs);

	/** Given focus when the menu opens, so a gamepad works without touching the mouse. */
	TSharedPtr<SWidget> GetFirstButton() const { return WalkButton; }

private:
	TSharedRef<SWidget> MakeButton(const FText& Label, const FSimpleDelegate& OnPressed);

	TSharedPtr<SWidget> WalkButton;
};
