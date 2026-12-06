# MonsterASP.NET Deployment Guide (`taqm.runasp.net`)

## 1. Prerequisites
- .NET 8 SDK (`dotnet --version`)
- Microsoft Web Deploy V3 (`msdeploy.exe`) or MonsterASP File Manager / FTP
- MonsterASP.NET WebDeploy `.publishSettings` file (stored **outside** Git)
- Production SQL Server connection string & Gemini API key

## 2. Database Migration (EF Core)
Apply EF Core migrations safely to your MonsterASP SQL Server database without embedding credentials in source control:

```powershell
$env:TAQM_DESIGN_CONNECTION = "Server=YOUR_DB_HOST;Database=YOUR_DB;User Id=YOUR_USER;Password=YOUR_PASSWORD;Encrypt=True;TrustServerCertificate=True;"
dotnet ef database update --project backend/src/Taqm.Infrastructure --startup-project backend/src/Taqm.Api --connection "$env:TAQM_DESIGN_CONNECTION"
```

## 3. Production Configuration (`appsettings.Production.json` — gitignored)
Never commit production secrets! Before running `dotnet publish`, generate `backend/src/Taqm.Api/appsettings.Production.json` locally (excluded by `.gitignore`) or configure Environment Variables / IIS AppSettings in the MonsterASP Control Panel:

```json
{
  "ConnectionStrings": {
    "DefaultConnection": "Server=...;Database=...;User Id=...;Password=...;Encrypt=True;TrustServerCertificate=True;MultipleActiveResultSets=True;"
  },
  "Jwt": {
    "Issuer": "https://taqm.runasp.net",
    "Audience": "taqm-mobile",
    "SecretKey": "<64-char random cryptographic string>",
    "AccessTokenExpirationMinutes": 30
  },
  "Gemini": {
    "ApiKey": "<SINGLE_GEMINI_API_KEY>",
    "Model": "gemini-2.5-flash",
    "DailyQuotaPerUser": 25
  },
  "Storage": {
    "Provider": "Local",
    "LocalBasePath": "wwwroot/uploads",
    "PublicBaseUrl": "https://taqm.runasp.net/uploads"
  },
  "Cors": {
    "AllowedOrigins": "https://taqm.runasp.net,http://taqm.runasp.net"
  },
  "Swagger": {
    "Enabled": true
  },
  "Database": {
    "AutoMigrateOnStartup": false
  }
}
```

## 4. Publish & Deploy via WebDeploy (`msdeploy.exe`)
```powershell
dotnet publish backend/src/Taqm.Api/Taqm.Api.csproj -c Release -o ./publish_out
```
Deploy `./publish_out` using `msdeploy.exe` with `-skip:Directory=wwwroot\\uploads` so live user uploads on disk are preserved across deployments, then verify:
- `https://taqm.runasp.net/health` -> `Healthy`
- `https://taqm.runasp.net/swagger` -> Swagger UI v1
- `POST https://taqm.runasp.net/api/v1/auth/register` -> `201 Created`
