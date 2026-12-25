namespace ParlorChat.Api.Endpoints;

public static class WebhookEndpoint
{
    public static void MapWebhookEndpoints(this WebApplication app)
    {
        app.MapDelete
        (
            "/api/webhook", 
            async 
            (
                string token,
                IWebhookService webhookService,
                IAuthService authService
            ) =>
            {
                var (isValid, _, _) = await authService.ValidateTokenAsync(token);
                if (!isValid)
                { 
                    return Results.Unauthorized();
                }

                await webhookService.UnregisterWebhookAsync(token);
                return Results.Ok();
            }
        )
        .WithName("UnregisterWebhook")
        .WithTags("Webhooks");
    }
}