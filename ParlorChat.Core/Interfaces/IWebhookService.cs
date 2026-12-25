public interface IWebhookService
{
    Task RegisterWebhookAsync(string token, string alias, string chatroomId, string webhookUrl);
    Task UnregisterWebhookAsync(string token);
    Task SendPendingMessagesAsync(string token, string chatroomId);
    Task BroadcastMessageAsync(string chatroomId, WebhookMessagePayload message, string? excludeAlias = null);
}