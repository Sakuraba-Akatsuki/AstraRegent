// Read binary assets from a verified release without loading any mod code.
using System.Buffers.Binary;
using System.Reflection.Metadata;
using System.Reflection.PortableExecutable;
using System.Security.Cryptography;
using System.Text.RegularExpressions;

if (args.Length != 3) throw new ArgumentException("Expected input DLL, asset list, output directory");
var expected = new Dictionary<string, string>(StringComparer.Ordinal);
foreach (string row in File.ReadLines(args[1]))
{
    var match = Regex.Match(row, @"^([a-f0-9]{64})  ([A-Za-z][a-zA-Z0-9._-]*)$");
    if (!match.Success || match.Groups[2].Value.Contains("..")) throw new InvalidDataException("Bad input list");
    expected.Add(match.Groups[2].Value, match.Groups[1].Value);
}
using var file = File.OpenRead(args[0]);
using var pe = new PEReader(file);
var meta = pe.GetMetadataReader();
var directory = pe.PEHeaders.CorHeader!.ResourcesDirectory;
var bytes = pe.GetSectionData(directory.RelativeVirtualAddress).GetContent(0, directory.Size);
Directory.CreateDirectory(args[2]);
int found = 0;
foreach (var handle in meta.ManifestResources)
{
    var r = meta.GetManifestResource(handle);
    string name = meta.GetString(r.Name);
    if (!expected.Remove(name, out string? digest)) continue;
    if (!r.Implementation.IsNil) throw new InvalidDataException(name);
    var resource = bytes.AsSpan().Slice(checked((int)r.Offset));
    var data = resource.Slice(sizeof(int), BinaryPrimitives.ReadInt32LittleEndian(resource));
    if (Convert.ToHexStringLower(SHA256.HashData(data)) != digest) throw new InvalidDataException(name);
    File.WriteAllBytes(Path.Combine(args[2], name + ".bin"), data);
    found++;
}
if (expected.Count != 0 || found == 0) throw new InvalidDataException("Missing input resources: " + string.Join(", ", expected.Keys));
Console.WriteLine($"Verified and extracted {found} embedded assets.");
