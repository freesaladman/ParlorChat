public interface IAuthService
{
    Task<bool> ValidatePrivateKeyAsync(string privateKey);
    Task<string> GenerateTokenAsync(string alias, string chatroomId);
    Task<(bool IsValid, string? Alias, string? ChatroomId)> ValidateTokenAsync(string token);
}