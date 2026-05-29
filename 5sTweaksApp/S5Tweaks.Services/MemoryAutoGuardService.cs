using System;
using System.Threading;
using System.Threading.Tasks;

namespace S5Tweaks.Services;

public sealed class MemoryAutoGuardService : IDisposable
{
	private readonly MemoryTrimService _trim = new();
	private CancellationTokenSource? _cts;
	private Task? _loop;
	private bool _busy;

	public bool IsRunning => _loop != null && !_loop.IsCompleted;

	public void Start()
	{
		Stop();
		_cts = new CancellationTokenSource();
		_loop = Task.Run(() => RunLoopAsync(_cts.Token));
	}

	public void Stop()
	{
		try
		{
			_cts?.Cancel();
		}
		catch
		{
		}
		_cts?.Dispose();
		_cts = null;
		_loop = null;
	}

	private async Task RunLoopAsync(CancellationToken token)
	{
		while (!token.IsCancellationRequested)
		{
			try
			{
				await Task.Delay(TimeSpan.FromSeconds(12), token);
				if (_busy || !_trim.ShouldAutoFlush())
				{
					continue;
				}
				_busy = true;
				await _trim.FlushAsync(MemoryFlushMode.SilentAuto, token);
			}
			catch (OperationCanceledException)
			{
				break;
			}
			catch
			{
			}
			finally
			{
				_busy = false;
			}
		}
	}

	public void Dispose()
	{
		Stop();
	}
}
