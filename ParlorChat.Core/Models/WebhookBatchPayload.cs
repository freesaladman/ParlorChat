public class WebhookBatchPayload
{
    public string ChatroomId { get; set; } = string.Empty;
    public List<WebhookMessagePayload> Messages { get; set; } = new();
    public string EventType { get; set; } = "pending_messages";
}