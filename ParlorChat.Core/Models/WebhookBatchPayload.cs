namespace ParlorChat.Core.Models;

public class WebhookBatchPayload
{
    public Guid ChatroomId { get; set; }
    public List<WebhookMessagePayload> Messages { get; set; } = new();
    public string EventType { get; set; } = "pending_messages";
}
