namespace ParlorChat.Core.Models;

public class CreateChatroomRequest
{
    public string Name { get; set; } = string.Empty;
    public bool IsPublic { get; set; }
    public string OwnerAlias { get; set; } = string.Empty;
}
