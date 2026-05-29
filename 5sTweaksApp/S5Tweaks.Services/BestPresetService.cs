using System.Collections.Generic;
using S5Tweaks.Models;

namespace S5Tweaks.Services;

public sealed class BestPresetService
{
	private readonly FullOptiPlanService _plan = new FullOptiPlanService();

	public IReadOnlyList<string> BuildForProfile(SystemProfile p, IReadOnlyList<TweakItem> catalog)
	{
		return _plan.BuildFullOptiTweakIds(p, catalog);
	}

	public string StepsSummary()
	{
		return "① Scan  →  ② FULL OPTI  →  ③ Review & Apply  →  ④ Restart";
	}
}
