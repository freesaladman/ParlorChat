namespace ParlorChat.Core.Models;

public class WebhookMessagePayload
{
    public required string MessageId { get; set; }
    public Guid ChatroomId { get; set; }
    public required string Message { get; set; }
    public required string Sender { get; set; }
    public DateTime Timestamp { get; set; }
    public List<AttachmentInfo>? Attachments { get; set; }
    public string EventType { get; set; } = "new_message";
}
