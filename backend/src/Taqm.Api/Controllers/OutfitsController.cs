using FluentValidation;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;
using Taqm.Application.DTOs;
using Taqm.Application.Interfaces;

namespace Taqm.Api.Controllers;

[Authorize]
[ApiController]
[Route("api/v1/outfits")]
public class OutfitsController : ControllerBase
{
    private readonly IOutfitService _outfits;
    private readonly ICurrentUserService _currentUser;

    public OutfitsController(IOutfitService outfits, ICurrentUserService currentUser)
    {
        _outfits = outfits;
        _currentUser = currentUser;
    }

    [HttpPost("generate")]
    [EnableRateLimiting("ai")]
    [ProducesResponseType(typeof(GenerateOutfitsResponse), StatusCodes.Status200OK)]
    public async Task<IActionResult> Generate(
        [FromBody] GenerateOutfitsRequest request,
        [FromServices] IValidator<GenerateOutfitsRequest> validator,
        CancellationToken ct)
    {
        await validator.ValidateAndThrowAsync(request, ct);
        return Ok(await _outfits.GenerateAsync(_currentUser.RequiredUserId, request, ct));
    }

    [HttpGet]
    [ProducesResponseType(typeof(IReadOnlyList<OutfitDto>), StatusCodes.Status200OK)]
    public async Task<IActionResult> List([FromQuery] DateOnly? fromDate, [FromQuery] DateOnly? toDate, CancellationToken ct) =>
        Ok(await _outfits.ListAsync(_currentUser.RequiredUserId, fromDate, toDate, ct));

    [HttpPost]
    [ProducesResponseType(typeof(OutfitDto), StatusCodes.Status201Created)]
    public async Task<IActionResult> Save(
        [FromBody] SaveOutfitRequest request,
        [FromServices] IValidator<SaveOutfitRequest> validator,
        CancellationToken ct)
    {
        await validator.ValidateAndThrowAsync(request, ct);
        var saved = await _outfits.SaveAsync(_currentUser.RequiredUserId, request, ct);
        return StatusCode(StatusCodes.Status201Created, saved);
    }

    [HttpPatch("{id:guid}/plan")]
    [ProducesResponseType(typeof(OutfitDto), StatusCodes.Status200OK)]
    public async Task<IActionResult> Plan(Guid id, [FromBody] PlanOutfitRequest request, CancellationToken ct) =>
        Ok(await _outfits.UpdatePlannedDateAsync(_currentUser.RequiredUserId, id, request.PlannedDate, ct));

    [HttpDelete("{id:guid}")]
    [ProducesResponseType(StatusCodes.Status204NoContent)]
    public async Task<IActionResult> Delete(Guid id, CancellationToken ct)
    {
        await _outfits.DeleteAsync(_currentUser.RequiredUserId, id, ct);
        return NoContent();
    }
}

public record PlanOutfitRequest(DateOnly? PlannedDate);
