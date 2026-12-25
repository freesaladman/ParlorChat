namespace ParlorChat.Api.Endpoints;

public static class EndpointExtensions
{
    public static void MapAllEndpoints(this WebApplication app)
    {
        app.MapChatroomEndpoints();
        app.MapAuthEndpoints();
        app.MapMessageEndpoints();
        app.MapVoiceEndpoints();
        app.MapWebhookEndpoints();
    }
}