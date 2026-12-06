using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace Taqm.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class AddOriginalAndProcessedImageUrls : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<string>(
                name: "OriginalImageUrl",
                table: "Garments",
                type: "nvarchar(1024)",
                maxLength: 1024,
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "ProcessedImageUrl",
                table: "Garments",
                type: "nvarchar(1024)",
                maxLength: 1024,
                nullable: true);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropColumn(
                name: "OriginalImageUrl",
                table: "Garments");

            migrationBuilder.DropColumn(
                name: "ProcessedImageUrl",
                table: "Garments");
        }
    }
}
