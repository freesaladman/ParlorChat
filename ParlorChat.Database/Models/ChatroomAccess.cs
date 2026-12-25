namespace ParlorChat.Database.Models;

public class ChatroomAccess
{
    public int Id { get; set; }
    public Guid ChatroomId { get; set; }
    public string Alias { get; set; } = string.Empty;
    public string PrivateKey { get; set; } = string.Empty;
    public DateTime GrantedAt { get; set; }
}
