namespace ParlorChat.Api.Endpoints;

public static class SendMessageEndpoint
{
    public static void MapMessageEndpoints(this WebApplication app)
    {
        app.MapPost("/api/messages",
            async (
                SendMessageRequest request, 
                IMessageService messageService, 
                IAuthService authService,
                IWebhookService webhookService
            ) =>
        {
            var (isValid, alias, chatroomId) = await authService.ValidateTokenAsync(request.Token);

            if (!isValid || alias == null || chatroomId is not { } roomId)
            {
                return Results.Unauthorized();
            }

            var messagePayload = await messageService.SendMessageAsync(roomId, alias, request.Message, request.Attachments);

            await webhookService.BroadcastMessageAsync(roomId, messagePayload, alias);

            return Results.Ok(new { MessageId = messagePayload.MessageId });
        })
        .WithName("SendMessage")
        .WithTags("Messages");
    }
}
