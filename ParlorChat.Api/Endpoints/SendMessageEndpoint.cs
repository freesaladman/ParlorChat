namespace ParlorChat.Api.Endpoints;

public static class SendMessageEndpoint
{
    public static void MapSendMessageEndpoint(this WebApplication app)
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

            if (!isValid || alias == null || chatroomId == null)
            {
                return Results.Unauthorized();
            }

            var messagePayload = await messageService.SendMessageAsync(chatroomId, alias, request.Message, request.Attachments);

            await webhookService.BroadcastMessageAsync(chatroomId, messagePayload, alias);

            return Results.Ok(new { MessageId = messagePayload.MessageId });
        })
        .WithName("SendMessage")
        .WithTags("Messages");
    }
}