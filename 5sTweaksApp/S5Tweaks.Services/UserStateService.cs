using System.IO;
using System.Text.Json;

namespace S5Tweaks.Services;

public sealed class UserStateService
{
	private static string StatePath => Path.Combine(AppPaths.ConfigRoot, "user-state.json");

	public UserState Load()
	{
		try
		{
			if (!File.Exists(StatePath))
			{
				return new UserState();
			}
			return JsonSerializer.Deserialize<UserState>(File.ReadAllText(StatePath)) ?? new UserState();
		}
		catch
		{
			return new UserState();
		}
	}

	public void Save(UserState state)
	{
		Directory.CreateDirectory(AppPaths.ConfigRoot);
		string contents = JsonSerializer.Serialize(state, new JsonSerializerOptions
		{
			WriteIndented = true
		});
		File.WriteAllText(StatePath, contents);
	}
}
