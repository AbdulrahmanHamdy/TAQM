using FluentValidation;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Taqm.Application.DTOs;
using Taqm.Application.Interfaces;

namespace Taqm.Api.Controllers;

[Authorize]
[ApiController]
[Route("api/v1/wear-logs")]
public class WearLogsController : ControllerBase
{
    private readonly IWearLogService _wearLogs;
    private readonly ICurrentUserService _currentUser;

    public WearLogsController(IWearLogService wearLogs, ICurrentUserService currentUser)
    {
        _wearLogs = wearLogs;
        _currentUser = currentUser;
    }

    [HttpGet]
    [ProducesResponseType(typeof(IReadOnlyList<WearLogDto>), StatusCodes.Status200OK)]
    public async Task<IActionResult> List([FromQuery] DateOnly? fromDate, [FromQuery] DateOnly? toDate, CancellationToken ct) =>
        Ok(await _wearLogs.ListAsync(_currentUser.RequiredUserId, fromDate, toDate, ct));

    [HttpPost]
    [ProducesResponseType(typeof(WearLogDto), StatusCodes.Status201Created)]
    public async Task<IActionResult> Create(
        [FromBody] CreateWearLogRequest request,
        [FromServices] IValidator<CreateWearLogRequest> validator,
        CancellationToken ct)
    {
        await validator.ValidateAndThrowAsync(request, ct);
        var created = await _wearLogs.CreateAsync(_currentUser.RequiredUserId, request, ct);
        return StatusCode(StatusCodes.Status201Created, created);
    }

    [HttpDelete("{id:guid}")]
    [ProducesResponseType(StatusCodes.Status204NoContent)]
    public async Task<IActionResult> Delete(Guid id, CancellationToken ct)
    {
        await _wearLogs.DeleteAsync(_currentUser.RequiredUserId, id, ct);
        return NoContent();
    }
}

[Authorize]
[ApiController]
[Route("api/v1/stats")]
public class StatsController : ControllerBase
{
    private readonly IStatsService _stats;
    private readonly ICurrentUserService _currentUser;

    public StatsController(IStatsService stats, ICurrentUserService currentUser)
    {
        _stats = stats;
        _currentUser = currentUser;
    }

    [HttpGet]
    [ProducesResponseType(typeof(WardrobeStatsDto), StatusCodes.Status200OK)]
    public async Task<IActionResult> Get(CancellationToken ct) =>
        Ok(await _stats.GetStatsAsync(_currentUser.RequiredUserId, ct));
}

[Authorize]
[ApiController]
[Route("api/v1/sync")]
public class SyncController : ControllerBase
{
    private readonly ISyncService _sync;
    private readonly ICurrentUserService _currentUser;

    public SyncController(ISyncService sync, ICurrentUserService currentUser)
    {
        _sync = sync;
        _currentUser = currentUser;
    }

    [HttpPost]
    [ProducesResponseType(typeof(SyncResponse), StatusCodes.Status200OK)]
    public async Task<IActionResult> Sync([FromBody] SyncRequest request, CancellationToken ct) =>
        Ok(await _sync.SyncAsync(_currentUser.RequiredUserId, request, ct));
}
