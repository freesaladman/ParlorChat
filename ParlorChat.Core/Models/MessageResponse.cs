namespace ParlorChat.Core.Models;

public class MessageResponse
{
    public string Id { get; set; } = string.Empty;
    public string Message { get; set; } = string.Empty;
    public string Sender { get; set; } = string.Empty;
    public DateTime Timestamp { get; set; }
    public List<AttachmentInfo>? Attachments { get; set; }
}
