namespace ParlorChat.Database.Models;

public class Message
{
    public int Id { get; set; }
    public string MessageId { get; set; } = string.Empty;
    public string ChatroomId { get; set; } = string.Empty;
    public string Sender { get; set; } = string.Empty;
    public string Content { get; set; } = string.Empty;
    public List<AttachmentInfo>? Attachments { get; set; }
    public DateTime Timestamp { get; set; }
}