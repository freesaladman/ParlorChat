namespace ParlorChat.Core.Interfaces;

public interface IWebhookService
{
    Task RegisterWebhookAsync(string token, string alias, Guid chatroomId, string webhookUrl);
    Task UnregisterWebhookAsync(string token);
    Task SendPendingMessagesAsync(string token, Guid chatroomId);
    Task BroadcastMessageAsync(Guid chatroomId, WebhookMessagePayload message, string? excludeAlias = null);
}
