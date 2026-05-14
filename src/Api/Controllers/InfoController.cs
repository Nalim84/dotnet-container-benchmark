using Microsoft.AspNetCore.Mvc;
using System.Runtime.InteropServices;

namespace Api.Controllers;

/// <summary>
/// Returns container and OS information.
/// Useful to verify which distro (Alpine or Debian) is running.
/// </summary>
[ApiController]
[Route("api/[controller]")]
[Produces("application/json")]
public sealed class InfoController : ControllerBase
{
    [HttpGet]
    [ProducesResponseType(typeof(ContainerInfo), StatusCodes.Status200OK)]
    public IActionResult Get()
    {
        return Ok(new ContainerInfo(
            MachineName: Environment.MachineName,
            OsDescription: RuntimeInformation.OSDescription,
            ProcessorCount: Environment.ProcessorCount,
            DotnetVersion: Environment.Version.ToString(),
            Distro: DetectDistro(),
            Tip: "Compare this between Alpine and Debian runs"
        ));
    }

    private static string DetectDistro()
    {
        try
        {
            if (System.IO.File.Exists("/etc/alpine-release"))
                return "Alpine Linux " + System.IO.File.ReadAllText("/etc/alpine-release").Trim();

            if (System.IO.File.Exists("/etc/os-release"))
            {
                var lines = System.IO.File.ReadAllLines("/etc/os-release");
                var pretty = lines.FirstOrDefault(l => l.StartsWith("PRETTY_NAME="));
                if (pretty != null)
                    return pretty.Replace("PRETTY_NAME=", "").Trim('"');
            }
        }
        catch { }

        return RuntimeInformation.OSDescription;
    }
}

public sealed record ContainerInfo(
    string MachineName,
    string OsDescription,
    int ProcessorCount,
    string DotnetVersion,
    string Distro,
    string Tip
);
