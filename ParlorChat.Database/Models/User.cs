namespace ParlorChat.Database.Models;

public class User
{
    public int Id { get; set; }
    public string Alias { get; set; } = string.Empty;
    public string ChatroomId { get; set; } = string.Empty;
    public string Token { get; set; } = string.Empty;
    public DateTime CreatedAt { get; set; }
}