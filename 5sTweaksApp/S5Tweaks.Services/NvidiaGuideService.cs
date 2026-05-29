namespace S5Tweaks.Services;

public static class NvidiaGuideService
{
	public static string GetControlPanelGuide()
	{
		return "NVIDIA Control Panel → Manage 3D settings → Global Settings\r\n────────────────────────────────────────────────────────────\r\n\r\nPerformance & latency\r\n• Low Latency Mode: On (test Ultra in-game)\r\n• Power management mode: Prefer maximum performance\r\n• Threaded optimization: On (test Off if you stutter)\r\n• Vertical sync: Off\r\n• Max Frame Rate: Off\r\n• Background Application Max Frame Rate: Off\r\n• Preferred refresh rate: Highest available\r\n\r\nImage quality (turn OFF for FPS)\r\n• Image Sharpening: Off\r\n• Ambient Occlusion: Off\r\n• Anisotropic filtering: Off\r\n• Antialiasing (all): Off\r\n• Texture filtering - Quality: High performance\r\n• MFAA: Off\r\n\r\nImportant\r\n• OpenGL rendering GPU: pick YOUR card (not Auto-select)\r\n• Monitor technology: Fixed refresh\r\n• G-Sync: leave OFF in Set Up G-Sync (competitive = less delay)\r\n• CUDA - GPUs: All\r\n• SILK Smoothness: Off (use「NVIDIA safe registry」in 5s first)\r\n\r\n5s does NOT run the full SummerHouse nvidia.bat — it can peg CPU.\r\nUse this guide +「NVIDIA safe registry」+ driver update button.";
	}
}
