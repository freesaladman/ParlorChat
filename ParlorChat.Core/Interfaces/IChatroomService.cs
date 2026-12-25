namespace ParlorChat.Core.Interfaces;

public interface IChatroomService
{
    Task<CreateChatroomResponse> CreateChatroomAsync(string name, bool isPublic, string ownerAlias);
    Task<bool> ValidateAccessAsync(Guid chatroomId, string privateKey);
    Task<bool> IsOwnerAsync(Guid chatroomId, string alias);
}
