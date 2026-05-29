using System;
using System.Collections.Generic;

namespace S5Tweaks.Services;

public sealed class GameProfileInfo
{
	public string Id { get; init; } = "";

	public string Title { get; init; } = "";

	public string Subtitle { get; init; } = "";

	public string Notes { get; init; } = "";

	public IReadOnlyList<string> TweakIds { get; init; } = Array.Empty<string>();
}
