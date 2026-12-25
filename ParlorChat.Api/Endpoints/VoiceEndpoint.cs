namespace ParlorChat.Api.Endpoints;

public static class VoiceEndpoint
{
    public static void MapVoiceEndpoints(this WebApplication app)
    {
        app.MapGet("/api/voice/{token}", async (
            string token,
            HttpContext context,
            IVoiceChatService voiceChatService,
            IAuthService authService) =>
        {
            var (isValid, alias, chatroomId) = await authService.ValidateTokenAsync(token);

            if (!isValid || alias == null || chatroomId == null)
            {
                context.Response.StatusCode = 401;
                return;
            }

            if (!context.WebSockets.IsWebSocketRequest)
            {
                context.Response.StatusCode = 400;
                return;
            }

            var webSocket = await context.WebSockets.AcceptWebSocketAsync();
            await voiceChatService.HandleVoiceConnectionAsync(token, webSocket);
        })
        .WithName("VoiceChat")
        .WithTags("Voice");
    }
}
