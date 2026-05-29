namespace S5Tweaks.Services;

public sealed record TutorialStep(string Id, string Title, string Detail, string ButtonLabel, TutorialAction Action);
