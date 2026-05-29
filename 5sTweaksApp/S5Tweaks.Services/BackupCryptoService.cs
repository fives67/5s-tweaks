using System;
using System.IO;
using System.Security.Cryptography;
using System.Text;
using Microsoft.Win32;

namespace S5Tweaks.Services;

public sealed class BackupCryptoService
{
	private static readonly byte[] Magic = new byte[4] { 83, 53, 69, 78 };

	private const int Pbkdf2Iterations = 100000;

	public void SaveEncryptedJson(string json, string basePath)
	{
		string path = (basePath.EndsWith(".s5enc", StringComparison.OrdinalIgnoreCase) ? basePath : (basePath + ".s5enc"));
		byte[] bytes = Encoding.UTF8.GetBytes(json);
		byte[] bytes2 = Protect(bytes);
		File.WriteAllBytes(path, bytes2);
	}

	private byte[] Protect(byte[] plain)
	{
		byte[] bytes = RandomNumberGenerator.GetBytes(16);
		byte[] bytes2 = RandomNumberGenerator.GetBytes(16);
		byte[] key = DeriveKey(bytes);
		using Aes aes = Aes.Create();
		aes.Mode = CipherMode.CBC;
		aes.Padding = PaddingMode.PKCS7;
		aes.KeySize = 256;
		aes.Key = key;
		aes.IV = bytes2;
		using ICryptoTransform cryptoTransform = aes.CreateEncryptor();
		byte[] array = cryptoTransform.TransformFinalBlock(plain, 0, plain.Length);
		using MemoryStream memoryStream = new MemoryStream();
		memoryStream.Write(Magic);
		memoryStream.WriteByte(1);
		memoryStream.Write(bytes);
		memoryStream.Write(bytes2);
		memoryStream.Write(BitConverter.GetBytes(array.Length));
		memoryStream.Write(array);
		return memoryStream.ToArray();
	}

	private byte[] DeriveKey(byte[] salt)
	{
		byte[] masterSecret = GetMasterSecret();
		byte[] bytes = Encoding.UTF8.GetBytes(GetMachineGuid());
		byte[] array = new byte[masterSecret.Length + bytes.Length];
		Buffer.BlockCopy(masterSecret, 0, array, 0, masterSecret.Length);
		Buffer.BlockCopy(bytes, 0, array, masterSecret.Length, bytes.Length);
		using Rfc2898DeriveBytes rfc2898DeriveBytes = new Rfc2898DeriveBytes(array, salt, 100000, HashAlgorithmName.SHA256);
		return rfc2898DeriveBytes.GetBytes(32);
	}

	private byte[] GetMasterSecret()
	{
		string path = Path.Combine(AppPaths.ConfigRoot, ".s5master");
		byte[] bytes = Encoding.UTF8.GetBytes("5sTweaks|v1|" + GetMachineGuid());
		if (File.Exists(path))
		{
			return ProtectedData.Unprotect(File.ReadAllBytes(path), bytes, DataProtectionScope.CurrentUser);
		}
		byte[] bytes2 = RandomNumberGenerator.GetBytes(32);
		byte[] bytes3 = ProtectedData.Protect(bytes2, bytes, DataProtectionScope.CurrentUser);
		File.WriteAllBytes(path, bytes3);
		return bytes2;
	}

	private static string GetMachineGuid()
	{
		try
		{
			using RegistryKey registryKey = Registry.LocalMachine.OpenSubKey("SOFTWARE\\Microsoft\\Cryptography");
			return registryKey?.GetValue("MachineGuid")?.ToString() ?? Environment.MachineName;
		}
		catch
		{
			return Environment.MachineName;
		}
	}
}
