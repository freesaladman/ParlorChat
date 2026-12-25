namespace ParlorChat.Api.Endpoints;

public static class SignInEndpoint
{
    public static void MapAuthEndpoints(this WebApplication app)
    {
        app.MapPost("/api/signin", async (
            SignInRequest request,
            IAuthService authService,
            IWebhookService webhookService,
            IChatroomService chatroomService) =>
        {
            var hasAccess = await chatroomService.ValidateAccessAsync(request.ChatroomId, request.PrivateKey);

            if (!hasAccess)
            {
                return Results.Unauthorized();
            }

            var token = await authService.GenerateTokenAsync(request.Alias, request.ChatroomId);

            await webhookService.RegisterWebhookAsync(token, request.Alias, request.ChatroomId, request.WebhookUrl);
            await webhookService.SendPendingMessagesAsync(token, request.ChatroomId);

            return Results.Ok(new SignInResponse
            {
                Token = token,
                ChatroomId = request.ChatroomId,
                Alias = request.Alias
            });
        })
        .WithName("SignIn")
        .WithTags("Authentication");
    }
}
