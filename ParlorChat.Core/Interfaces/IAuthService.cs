namespace ParlorChat.Core.Interfaces;

public interface IAuthService
{
    Task<string> GenerateTokenAsync(string alias, Guid chatroomId);
    Task<(bool IsValid, string? Alias, Guid? ChatroomId)> ValidateTokenAsync(string token);
}
