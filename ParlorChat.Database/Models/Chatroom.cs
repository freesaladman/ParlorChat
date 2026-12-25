namespace ParlorChat.Database.Models;

public class Chatroom
{
    public int Id { get; set; }
    public string ChatroomId { get; set; } = string.Empty;
    public string Name { get; set; } = string.Empty;
    public string OwnerAlias { get; set; } = string.Empty;
    public bool IsPublic { get; set; }
    public string PrivateKey { get; set; } = string.Empty;
    public DateTime CreatedAt { get; set; }
}