using System.Security.Claims;
using Taqm.Application.Exceptions;
using Taqm.Application.Interfaces;

namespace Taqm.Api.Services;

public class CurrentUserService : ICurrentUserService
{
    private readonly IHttpContextAccessor _accessor;

    public CurrentUserService(IHttpContextAccessor accessor) => _accessor = accessor;

    public Guid? UserId
    {
        get
        {
            var raw = _accessor.HttpContext?.User?.FindFirstValue(ClaimTypes.NameIdentifier)
                      ?? _accessor.HttpContext?.User?.FindFirstValue("sub");
            return Guid.TryParse(raw, out var id) ? id : null;
        }
    }

    public Guid RequiredUserId =>
        UserId ?? throw new UnauthorizedException("Authenticated user context is missing.");
}
