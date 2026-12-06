using FluentValidation;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;
using Taqm.Application.DTOs;
using Taqm.Application.Interfaces;

namespace Taqm.Api.Controllers;

[Authorize]
[ApiController]
[Route("api/v1/fit-check")]
public class FitCheckController : ControllerBase
{
    private readonly IFitCheckService _fitCheck;
    private readonly ICurrentUserService _currentUser;

    public FitCheckController(IFitCheckService fitCheck, ICurrentUserService currentUser)
    {
        _fitCheck = fitCheck;
        _currentUser = currentUser;
    }

    /// <summary>
    /// Analyzes an outfit photo purely in memory for clothing coordination & occasion suitability.
    /// Fit Check photos are never saved permanently to disk or cloud storage.
    /// </summary>
    [HttpPost("analyze")]
    [EnableRateLimiting("ai")]
    [RequestSizeLimit(8 * 1024 * 1024)]
    [ProducesResponseType(typeof(FitCheckAnalysisResponse), StatusCodes.Status200OK)]
    public async Task<IActionResult> Analyze(
        IFormFile file,
        [FromForm] string? occasion,
        [FromForm] string? language,
        CancellationToken ct)
    {
        if (file is null || file.Length == 0)
            return BadRequest(new ProblemDetails { Title = "missing_file", Detail = "An outfit image file is required." });

        await using var stream = file.OpenReadStream();
        var result = await _fitCheck.AnalyzeFitAsync(
            _currentUser.RequiredUserId,
            stream,
            occasion ?? "Casual",
            language == "en" ? "en" : "ar",
            ct);

        return Ok(result);
    }

    [HttpPost("improve")]
    [EnableRateLimiting("ai")]
    [ProducesResponseType(typeof(ImproveOutfitResponse), StatusCodes.Status200OK)]
    public async Task<IActionResult> Improve(
        [FromBody] ImproveOutfitRequest request,
        [FromServices] IValidator<ImproveOutfitRequest> validator,
        CancellationToken ct)
    {
        await validator.ValidateAndThrowAsync(request, ct);
        return Ok(await _fitCheck.ImproveFitAsync(_currentUser.RequiredUserId, request, ct));
    }
}
