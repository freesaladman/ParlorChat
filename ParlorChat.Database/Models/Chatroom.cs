namespace ParlorChat.Database.Models;

public class Chatroom
{
    public int Id { get; set; }
    public Guid ChatroomId { get; set; }
    public string Name { get; set; } = string.Empty;
    public string OwnerAlias { get; set; } = string.Empty;
    public bool IsPublic { get; set; }
    public string PrivateKey { get; set; } = string.Empty;
    public DateTime CreatedAt { get; set; }
}
