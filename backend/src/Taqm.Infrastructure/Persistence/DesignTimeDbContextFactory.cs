using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Design;

namespace Taqm.Infrastructure.Persistence;

public class DesignTimeDbContextFactory : IDesignTimeDbContextFactory<TaqmDbContext>
{
    public TaqmDbContext CreateDbContext(string[] args)
    {
        var conn = Environment.GetEnvironmentVariable("TAQM_DESIGN_CONNECTION")
                   ?? "Server=(localdb)\\mssqllocaldb;Database=TaqmDesign;Trusted_Connection=True;";
        var options = new DbContextOptionsBuilder<TaqmDbContext>()
            .UseSqlServer(conn)
            .Options;
        return new TaqmDbContext(options);
    }
}
