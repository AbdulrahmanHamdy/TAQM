using FluentValidation;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;
using Taqm.Application.DTOs;
using Taqm.Application.Interfaces;
using Taqm.Domain.Enums;

namespace Taqm.Api.Controllers;

[Authorize]
[ApiController]
[Route("api/v1/garments")]
public class GarmentsController : ControllerBase
{
    private readonly IGarmentService _garments;
    private readonly ICurrentUserService _currentUser;

    public GarmentsController(IGarmentService garments, ICurrentUserService currentUser)
    {
        _garments = garments;
        _currentUser = currentUser;
    }

    [HttpGet]
    [ProducesResponseType(typeof(IReadOnlyList<GarmentDto>), StatusCodes.Status200OK)]
    public async Task<IActionResult> List(
        [FromQuery] GarmentCategory? category,
        [FromQuery] string? color,
        [FromQuery] string? season,
        [FromQuery] bool? favoritesOnly,
        [FromQuery] string? search,
        CancellationToken ct)
    {
        var items = await _garments.ListAsync(
            _currentUser.RequiredUserId,
            new GarmentFilterQuery(category, color, season, favoritesOnly, search),
            ct);
        return Ok(items);
    }

    [HttpGet("{id:guid}")]
    [ProducesResponseType(typeof(GarmentDto), StatusCodes.Status200OK)]
    public async Task<IActionResult> GetById(Guid id, CancellationToken ct) =>
        Ok(await _garments.GetByIdAsync(_currentUser.RequiredUserId, id, ct));

    [HttpPost]
    [ProducesResponseType(typeof(GarmentDto), StatusCodes.Status201Created)]
    public async Task<IActionResult> Create(
        [FromBody] CreateGarmentRequest request,
        [FromServices] IValidator<CreateGarmentRequest> validator,
        CancellationToken ct)
    {
        await validator.ValidateAndThrowAsync(request, ct);
        var created = await _garments.CreateAsync(_currentUser.RequiredUserId, request, ct);
        return CreatedAtAction(nameof(GetById), new { id = created.Id }, created);
    }

    [HttpPut("{id:guid}")]
    [ProducesResponseType(typeof(GarmentDto), StatusCodes.Status200OK)]
    public async Task<IActionResult> Update(
        Guid id,
        [FromBody] UpdateGarmentRequest request,
        [FromServices] IValidator<UpdateGarmentRequest> validator,
        CancellationToken ct)
    {
        await validator.ValidateAndThrowAsync(request, ct);
        return Ok(await _garments.UpdateAsync(_currentUser.RequiredUserId, id, request, ct));
    }

    [HttpDelete("{id:guid}")]
    [ProducesResponseType(StatusCodes.Status204NoContent)]
    public async Task<IActionResult> Delete(Guid id, CancellationToken ct)
    {
        await _garments.DeleteAsync(_currentUser.RequiredUserId, id, ct);
        return NoContent();
    }

    [HttpPost("upload")]
    [RequestSizeLimit(8 * 1024 * 1024)]
    public async Task<IActionResult> UploadImage(IFormFile file, CancellationToken ct)
    {
        if (file is null || file.Length == 0)
            return BadRequest(new ProblemDetails { Title = "missing_file", Detail = "An image file is required." });

        await using var stream = file.OpenReadStream();
        var (imageUrl, thumbUrl, sha256) = await _garments.UploadGarmentImageAsync(
            _currentUser.RequiredUserId, stream, file.FileName, ct);

        return Ok(new
        {
            imageUrl,
            processedImageUrl = imageUrl,
            originalImageUrl = imageUrl,
            thumbnailUrl = thumbUrl,
            sha256
        });
    }

    [HttpPost("upload-pair")]
    [RequestSizeLimit(16 * 1024 * 1024)]
    [ProducesResponseType(typeof(UploadGarmentImagePairResponse), StatusCodes.Status200OK)]
    public async Task<IActionResult> UploadImagePair(
        IFormFile processedFile,
        IFormFile? originalFile,
        CancellationToken ct)
    {
        if (processedFile is null || processedFile.Length == 0)
            return BadRequest(new ProblemDetails { Title = "missing_file", Detail = "A processed garment image file is required." });

        await using var processedStream = processedFile.OpenReadStream();
        await using var originalStream = originalFile is { Length: > 0 } ? originalFile.OpenReadStream() : null;

        var result = await _garments.UploadGarmentImagePairAsync(
            _currentUser.RequiredUserId,
            originalStream,
            processedStream,
            ct);

        return Ok(result);
    }

    [HttpPost("extract-clean")]
    [EnableRateLimiting("ai")]
    [RequestSizeLimit(16 * 1024 * 1024)]
    [ProducesResponseType(typeof(ExtractCleanGarmentResponse), StatusCodes.Status200OK)]
    public async Task<IActionResult> ExtractCleanGarment(
        IFormFile originalFile,
        IFormFile? processedFile,
        [FromForm] bool includeAnalysis = true,
        CancellationToken ct = default)
    {
        if (originalFile is null || originalFile.Length == 0)
            return BadRequest(new ProblemDetails { Title = "missing_file", Detail = "An original garment image file is required." });

        await using var originalStream = originalFile.OpenReadStream();
        await using var fallbackStream = processedFile is { Length: > 0 } ? processedFile.OpenReadStream() : null;

        var result = await _garments.ExtractCleanGarmentAsync(
            _currentUser.RequiredUserId,
            originalStream,
            fallbackStream,
            includeAnalysis,
            ct);

        return Ok(result);
    }

    [HttpPost("analyze")]
    [EnableRateLimiting("ai")]
    [RequestSizeLimit(8 * 1024 * 1024)]
    [ProducesResponseType(typeof(GarmentAnalysisDto), StatusCodes.Status200OK)]
    public async Task<IActionResult> AnalyzeImage(IFormFile file, CancellationToken ct)
    {
        if (file is null || file.Length == 0)
            return BadRequest(new ProblemDetails { Title = "missing_file", Detail = "An image file is required." });

        await using var stream = file.OpenReadStream();
        var result = await _garments.AnalyzeImageAsync(
            _currentUser.RequiredUserId, stream, file.ContentType, ct);
        return Ok(result);
    }
}
