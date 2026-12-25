namespace ParlorChat.Api.Endpoints;

public static class ChatroomEndpoint
{
    public static void MapChatroomEndpoints(this WebApplication app)
    {
        app.MapPost("/api/chatrooms", async (
            CreateChatroomRequest request,
            IChatroomService chatroomService) =>
        {
            var response = await chatroomService.CreateChatroomAsync(request.Name, request.IsPublic, request.OwnerAlias);
            return Results.Ok(response);
        })
        .WithName("CreateChatroom")
        .WithTags("Chatrooms");
    }
}
