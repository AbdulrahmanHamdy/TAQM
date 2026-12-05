namespace Taqm.Application.Exceptions;

public class TaqmException : Exception
{
    public int StatusCode { get; }
    public string ErrorCode { get; }

    public TaqmException(string message, int statusCode = 400, string errorCode = "taqm_error", Exception? inner = null)
        : base(message, inner)
    {
        StatusCode = statusCode;
        ErrorCode = errorCode;
    }
}

public class NotFoundException : TaqmException
{
    public NotFoundException(string message) : base(message, 404, "not_found") { }
}

public class UnauthorizedException : TaqmException
{
    public UnauthorizedException(string message) : base(message, 401, "unauthorized") { }
}

public class ConflictException : TaqmException
{
    public ConflictException(string message) : base(message, 409, "conflict") { }
}

public class QuotaExceededException : TaqmException
{
    public QuotaExceededException(string message) : base(message, 429, "ai_quota_exceeded") { }
}

public class ExternalServiceException : TaqmException
{
    public ExternalServiceException(string message, int statusCode = 503, Exception? inner = null)
        : base(message, statusCode, "external_service_unavailable", inner) { }
}
