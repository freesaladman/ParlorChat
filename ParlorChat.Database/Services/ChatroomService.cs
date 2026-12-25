using Microsoft.EntityFrameworkCore;
using ParlorChat.Database.Models;

namespace ParlorChat.Database.Services;

public class ChatroomService(MessagingDbContext context) : IChatroomService
{
    public async Task<CreateChatroomResponse> CreateChatroomAsync(string name, bool isPublic, string ownerAlias)
    {
        var chatroomId = Guid.NewGuid().ToString();
        var privateKey = Guid.NewGuid().ToString();

        var chatroom = new Chatroom
        {
            ChatroomId = chatroomId,
            Name = name,
            OwnerAlias = ownerAlias,
            IsPublic = isPublic,
            PrivateKey = privateKey,
            CreatedAt = DateTime.UtcNow
        };

        context.Chatrooms.Add(chatroom);

        var ownerAccess = new ChatroomAccess
        {
            ChatroomId = chatroomId,
            Alias = ownerAlias,
            PrivateKey = privateKey,
            GrantedAt = DateTime.UtcNow
        };

        context.ChatroomAccess.Add(ownerAccess);
        await context.SaveChangesAsync();

        return new CreateChatroomResponse
        {
            ChatroomId = chatroomId,
            PrivateKey = privateKey,
            Name = name,
            IsPublic = isPublic,
        };
    }

    public async Task<bool> ValidateAccessAsync(string chatroomId, string privateKey)
    {
        var chatroom = await context.Chatrooms.FirstOrDefaultAsync(c => c.ChatroomId == chatroomId);
        if (chatroom == null) return false;

        if (chatroom.IsPublic)
        {
            return chatroom.PrivateKey == privateKey;
        }

        var hasAccess = await context.ChatroomAccess
            .AnyAsync(ca => ca.ChatroomId == chatroomId && ca.PrivateKey == privateKey);

        return hasAccess;
    }

    public async Task<bool> IsOwnerAsync(string chatroomId, string alias)
    {
        var chatroom = await context.Chatrooms
            .FirstOrDefaultAsync(c => c.ChatroomId == chatroomId);

        return chatroom?.OwnerAlias == alias;
    }

    public async Task<Chatroom?> GetChatroomAsync(string chatroomId)
    {
        return await context.Chatrooms.FirstOrDefaultAsync(c => c.ChatroomId == chatroomId);
    }
}