namespace ParlorChat.Database.Models;

public class ChatroomAccess
{
    public int Id { get; set; }
    public string ChatroomId { get; set; } = string.Empty;
    public string Alias { get; set; } = string.Empty;
    public string PrivateKey { get; set; } = string.Empty;
    public DateTime GrantedAt { get; set; }
}