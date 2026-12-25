namespace ParlorChat.Database.Models;

public class WebhookRegistration
{
    public int Id { get; set; }
    public string Token { get; set; } = string.Empty;
    public string Alias { get; set; } = string.Empty;
    public string ChatroomId { get; set; } = string.Empty;
    public string WebhookUrl { get; set; } = string.Empty;
    public DateTime RegisteredAt { get; set; }
}