public interface IChatroomService
{
    Task<CreateChatroomResponse> CreateChatroomAsync(string name, bool isPublic, string ownerAlias);
    Task<bool> ValidateAccessAsync(string chatroomId, string privateKey);
    Task<bool> IsOwnerAsync(string chatroomId, string alias);
    Task<Chatroom?> GetChatroomAsync(string chatroomId);
}