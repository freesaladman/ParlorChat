using Microsoft.EntityFrameworkCore;
using ParlorChat.Database.Models;

namespace ParlorChat.Database.Services;

public class AuthService(MessagingDbContext context, IChatroomService chatroomService)
    : IAuthService
{
    private readonly IChatroomService _chatroomService = chatroomService;

    public async Task<bool> ValidatePrivateKeyAsync(string privateKey)
    {
        return privateKey == "dev-key";
    }

    public async Task<string> GenerateTokenAsync(string alias, string chatroomId)
    {
        var token = Guid.NewGuid().ToString();
        
        var existingUser = await context.Users
            .FirstOrDefaultAsync(u => u.Alias == alias && u.ChatroomId == chatroomId);

        if (existingUser != null)
        {
            existingUser.Token = token;
            existingUser.CreatedAt = DateTime.UtcNow;
        }
        else
        {
            var user = new User
            {
                Alias = alias,
                ChatroomId = chatroomId,
                Token = token,
                CreatedAt = DateTime.UtcNow
            };
            context.Users.Add(user);
        }

        await context.SaveChangesAsync();
        return token;
    }

    public async Task<(bool IsValid, string? Alias, string? ChatroomId)> ValidateTokenAsync(string token)
    {
        var user = await context.Users.FirstOrDefaultAsync(u => u.Token == token);
        
        if (user == null)
            return (false, null, null);

        return (true, user.Alias, user.ChatroomId);
    }
}