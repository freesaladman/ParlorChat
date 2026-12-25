public interface IMessageService
{
    Task<WebhookMessagePayload> SendMessageAsync(string chatroomId, string sender, string message, List<AttachmentInfo>? attachments = null);
    Task<List<WebhookMessagePayload>> GetPendingMessagesAsync(string chatroomId, string alias);
}