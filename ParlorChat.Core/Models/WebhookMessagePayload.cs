public class WebhookMessagePayload
{
    public string MessageId { get; set; }
    public string ChatroomId { get; set; }
    public string Message { get; set; }
    public string Sender { get; set; }
    public DateTime Timestamp { get; set; }
    public List<AttachmentInfo>? Attachments { get; set; }
    public string EventType { get; set; } = "new_message";
}