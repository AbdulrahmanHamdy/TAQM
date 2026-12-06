using FluentValidation;
using Taqm.Application.DTOs;

namespace Taqm.Application.Validators;

public class RegisterRequestValidator : AbstractValidator<RegisterRequest>
{
    public RegisterRequestValidator()
    {
        RuleFor(x => x.Email).NotEmpty().EmailAddress().MaximumLength(256);
        RuleFor(x => x.Password).NotEmpty().MinimumLength(8).MaximumLength(128);
        RuleFor(x => x.DisplayName).NotEmpty().MinimumLength(2).MaximumLength(80);
        RuleFor(x => x.PreferredLanguage).Must(l => l is "ar" or "en")
            .WithMessage("PreferredLanguage must be 'ar' or 'en'.");
    }
}

public class LoginRequestValidator : AbstractValidator<LoginRequest>
{
    public LoginRequestValidator()
    {
        RuleFor(x => x.Email).NotEmpty().EmailAddress();
        RuleFor(x => x.Password).NotEmpty();
    }
}

public class CreateGarmentRequestValidator : AbstractValidator<CreateGarmentRequest>
{
    public CreateGarmentRequestValidator()
    {
        RuleFor(x => x.Name).NotEmpty().MaximumLength(120);
        RuleFor(x => x.Category).IsInEnum();
        RuleFor(x => x.SubType).NotEmpty().MaximumLength(60);
        RuleFor(x => x.PrimaryColor).NotEmpty().MaximumLength(40);
        RuleFor(x => x.PrimaryColorHex).NotEmpty().Matches(@"^#[0-9A-Fa-f]{6}$")
            .WithMessage("PrimaryColorHex must be a 6-digit hex color like #163621.");
        RuleFor(x => x.Pattern).NotEmpty().MaximumLength(40);
        RuleFor(x => x.Formality).InclusiveBetween(1, 5);
        RuleFor(x => x.ImageUrl).NotEmpty().MaximumLength(1024);
        RuleFor(x => x.PurchasePrice).GreaterThanOrEqualTo(0).When(x => x.PurchasePrice.HasValue);
    }
}

public class UpdateGarmentRequestValidator : AbstractValidator<UpdateGarmentRequest>
{
    public UpdateGarmentRequestValidator()
    {
        RuleFor(x => x.Name).NotEmpty().MaximumLength(120);
        RuleFor(x => x.Category).IsInEnum();
        RuleFor(x => x.SubType).NotEmpty().MaximumLength(60);
        RuleFor(x => x.PrimaryColor).NotEmpty().MaximumLength(40);
        RuleFor(x => x.PrimaryColorHex).NotEmpty().Matches(@"^#[0-9A-Fa-f]{6}$");
        RuleFor(x => x.Pattern).NotEmpty().MaximumLength(40);
        RuleFor(x => x.Formality).InclusiveBetween(1, 5);
        RuleFor(x => x.PurchasePrice).GreaterThanOrEqualTo(0).When(x => x.PurchasePrice.HasValue);
    }
}

public class GenerateOutfitsRequestValidator : AbstractValidator<GenerateOutfitsRequest>
{
    public GenerateOutfitsRequestValidator()
    {
        RuleFor(x => x.Occasion).NotEmpty().MinimumLength(2).MaximumLength(300);
        RuleFor(x => x.WeatherSummary).MaximumLength(150).When(x => x.WeatherSummary is not null);
        RuleFor(x => x.Preferences).MaximumLength(300).When(x => x.Preferences is not null);
        RuleFor(x => x.TemperatureC).InclusiveBetween(-40, 65).When(x => x.TemperatureC.HasValue);
    }
}

public class SaveOutfitRequestValidator : AbstractValidator<SaveOutfitRequest>
{
    public SaveOutfitRequestValidator()
    {
        RuleFor(x => x.Name).NotEmpty().MaximumLength(120);
        RuleFor(x => x.Occasion).MaximumLength(200).When(x => x.Occasion is not null);
        RuleFor(x => x.Items).NotEmpty().Must(items => items.Count <= 12)
            .WithMessage("An outfit must contain between 1 and 12 garments.");
        RuleForEach(x => x.Items).ChildRules(item =>
        {
            item.RuleFor(i => i.GarmentId).NotEmpty();
            item.RuleFor(i => i.SlotType).IsInEnum();
            item.RuleFor(i => i.Scale).InclusiveBetween(0.3, 3.0);
        });
    }
}

public class CreateWearLogRequestValidator : AbstractValidator<CreateWearLogRequest>
{
    public CreateWearLogRequestValidator()
    {
        RuleFor(x => x)
            .Must(x => x.OutfitId.HasValue || x.GarmentId.HasValue)
            .WithMessage("Either OutfitId or GarmentId must be provided.");
        RuleFor(x => x.Notes).MaximumLength(400).When(x => x.Notes is not null);
    }
}

public class ImproveOutfitRequestValidator : AbstractValidator<ImproveOutfitRequest>
{
    public ImproveOutfitRequestValidator()
    {
        RuleFor(x => x.Occasion).NotEmpty().MaximumLength(100);
        RuleFor(x => x.FitCheckSummary).MaximumLength(1500).When(x => x.FitCheckSummary is not null);
        RuleFor(x => x.Language).Must(l => l is "ar" or "en");
    }
}
