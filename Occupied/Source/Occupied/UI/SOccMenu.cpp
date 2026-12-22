#include "UI/SOccMenu.h"

#include "Styling/CoreStyle.h"
#include "Widgets/Input/SButton.h"
#include "Widgets/Layout/SBorder.h"
#include "Widgets/SBoxPanel.h"
#include "Widgets/Text/STextBlock.h"

#define LOCTEXT_NAMESPACE "OccMenu"

void SOccMenu::Construct(const FArguments& InArgs)
{
	const TSharedRef<SWidget> Walk = MakeButton(LOCTEXT("Walk", "Walk the grey room"), InArgs._OnWalk);
	WalkButton = Walk;

	ChildSlot
	[
		SNew(SBorder)
		.BorderImage(FCoreStyle::Get().GetBrush("GenericWhiteBox"))
		.BorderBackgroundColor(FLinearColor(0.01f, 0.01f, 0.01f, 0.85f))
		.HAlign(HAlign_Center)
		.VAlign(VAlign_Center)
		[
			SNew(SVerticalBox)
			+ SVerticalBox::Slot()
			.AutoHeight()
			.HAlign(HAlign_Center)
			.Padding(0.0f, 0.0f, 0.0f, 40.0f)
			[
				SNew(STextBlock)
				.Text(LOCTEXT("Title", "OCCUPIED"))
				.Font(FCoreStyle::GetDefaultFontStyle("Regular", 48))
				.ColorAndOpacity(FLinearColor::White)
			]
			+ SVerticalBox::Slot()
			.AutoHeight()
			.Padding(0.0f, 6.0f)
			[
				Walk
			]
			+ SVerticalBox::Slot()
			.AutoHeight()
			.Padding(0.0f, 6.0f)
			[
				MakeButton(LOCTEXT("Quit", "Quit"), InArgs._OnQuit)
			]
		]
	];
}

TSharedRef<SWidget> SOccMenu::MakeButton(const FText& Label, const FSimpleDelegate& OnPressed)
{
	return SNew(SButton)
		.HAlign(HAlign_Center)
		.ContentPadding(FMargin(48.0f, 14.0f))
		.OnClicked_Lambda([OnPressed]()
		{
			OnPressed.ExecuteIfBound();
			return FReply::Handled();
		})
		[
			SNew(STextBlock)
			.Text(Label)
			.Font(FCoreStyle::GetDefaultFontStyle("Regular", 20))
		];
}

#undef LOCTEXT_NAMESPACE
