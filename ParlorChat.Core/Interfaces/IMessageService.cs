namespace ParlorChat.Core.Interfaces;

public interface IMessageService
{
    Task<WebhookMessagePayload> SendMessageAsync(Guid chatroomId, string sender, string message, List<AttachmentInfo>? attachments = null);
    Task<List<WebhookMessagePayload>> GetPendingMessagesAsync(Guid chatroomId, string alias);
}
