namespace ParlorChat.Core.Models;

public class CreateChatroomResponse
{
    public Guid ChatroomId { get; set; }
    public string PrivateKey { get; set; } = string.Empty;
    public string Name { get; set; } = string.Empty;
    public bool IsPublic { get; set; }
}
