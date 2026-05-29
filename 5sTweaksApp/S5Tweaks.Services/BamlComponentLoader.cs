using System;
using System.IO;
using System.Linq;
using System.Reflection;
using System.Windows;
using System.Windows.Baml2006;
using System.Windows.Markup;
using System.Xaml;
using System.Xaml.Permissions;

namespace S5Tweaks.Services;

public static class BamlComponentLoader
{
	public static void LoadComponent(object component, Uri resourceLocator)
	{
		string path = GetComponentPath(resourceLocator);
		LoadComponent(component, path);
	}

	public static void LoadComponent(object component, string componentXamlPath)
	{
		string bamlName = ToBamlResourceName(componentXamlPath);
		Assembly asm = component.GetType().Assembly;
		Stream? stream = asm.GetManifestResourceStream(bamlName);
		if (stream == null)
		{
			string? match = asm.GetManifestResourceNames()
				.FirstOrDefault(n => n.Equals(bamlName, StringComparison.OrdinalIgnoreCase));
			if (match == null)
			{
				string available = string.Join(", ", asm.GetManifestResourceNames().Where(n => n.EndsWith(".baml", StringComparison.OrdinalIgnoreCase)));
				throw new IOException($"Cannot locate resource '{bamlName}'. Embedded BAML: {available}");
			}
			stream = asm.GetManifestResourceStream(match);
		}
		using (stream)
		{
			LoadBamlStream(component, stream!, asm);
		}
	}

	private static void LoadBamlStream(object component, Stream stream, Assembly asm)
	{
		Baml2006Reader reader = new Baml2006Reader(stream);
		XamlObjectWriterSettings settings = new XamlObjectWriterSettings
		{
			RootObjectInstance = component,
			AccessLevel = XamlAccessLevel.AssemblyAccessTo(asm)
		};
		XamlObjectWriter writer = new XamlObjectWriter(reader.SchemaContext, settings);
		while (reader.Read())
		{
			writer.WriteNode(reader);
		}
	}

	private static string GetComponentPath(Uri uri)
	{
		string s = uri.OriginalString;
		foreach (string marker in new[] { ";component/", "/component/" })
		{
			int i = s.IndexOf(marker, StringComparison.OrdinalIgnoreCase);
			if (i >= 0)
			{
				return s[(i + marker.Length)..];
			}
		}
		return s.TrimStart('/');
	}

	private static string ToBamlResourceName(string componentXamlPath)
	{
		string path = componentXamlPath.Replace('\\', '/').TrimStart('/');
		if (!path.EndsWith(".xaml", StringComparison.OrdinalIgnoreCase))
		{
			path += ".xaml";
		}
		return path.Replace(".xaml", ".baml", StringComparison.OrdinalIgnoreCase);
	}
}
