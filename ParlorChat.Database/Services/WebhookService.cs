using Microsoft.EntityFrameworkCore;
using ParlorChat.Database.Models;

namespace ParlorChat.Database.Services;

public class WebhookService(MessagingDbContext context, HttpClient httpClient) : IWebhookService
{
    public async Task RegisterWebhookAsync(string token, string alias, Guid chatroomId, string webhookUrl)
    {
        var existing = await context.WebhookRegistrations
            .FirstOrDefaultAsync(w => w.Alias == alias && w.ChatroomId == chatroomId);

        if (existing != null)
        {
            existing.Token = token;
            existing.WebhookUrl = webhookUrl;
            existing.RegisteredAt = DateTime.UtcNow;
        }
        else
        {
            var registration = new WebhookRegistration
            {
                Token = token,
                Alias = alias,
                ChatroomId = chatroomId,
                WebhookUrl = webhookUrl,
                RegisteredAt = DateTime.UtcNow
            };
            context.WebhookRegistrations.Add(registration);
        }

        await context.SaveChangesAsync();
    }

    public async Task UnregisterWebhookAsync(string token)
    {
        var registration = await context.WebhookRegistrations
            .FirstOrDefaultAsync(w => w.Token == token);

        if (registration != null)
        {
            context.WebhookRegistrations.Remove(registration);
            await context.SaveChangesAsync();
        }
    }

    public async Task SendPendingMessagesAsync(string token, Guid chatroomId)
    {
        var registration = await context.WebhookRegistrations
            .FirstOrDefaultAsync(w => w.Token == token);

        if (registration == null) return;

        var messages = await context.Messages
            .Where(m => m.ChatroomId == chatroomId)
            .OrderBy(m => m.Timestamp)
            .ToListAsync();

        if (!messages.Any()) return;

        var webhookMessages = messages.Select(m => new WebhookMessagePayload
            {
                MessageId = m.MessageId,
                ChatroomId = m.ChatroomId,
                Message = m.Content,
                Sender = m.Sender,
                Timestamp = m.Timestamp,
                Attachments = m.Attachments
            })
            .ToList();

        var payload = new WebhookBatchPayload { ChatroomId = chatroomId, Messages = webhookMessages };

        try
        {
            var json = System.Text.Json.JsonSerializer.Serialize(payload);
            var content = new StringContent(json, System.Text.Encoding.UTF8, "application/json");
            await httpClient.PostAsync(registration.WebhookUrl, content);
        }
        catch
        {
        }
    }

    public async Task BroadcastMessageAsync(Guid chatroomId, WebhookMessagePayload message, string? excludeAlias = null)
    {
        var registrations = await context.WebhookRegistrations
            .Where(w => w.ChatroomId == chatroomId && w.Alias != excludeAlias)
            .ToListAsync();

        var json = System.Text.Json.JsonSerializer.Serialize(message);
        var tasks = registrations.Select(async registration =>
        {
            try
            {
                var content = new StringContent(json, System.Text.Encoding.UTF8, "application/json");
                await httpClient.PostAsync(registration.WebhookUrl, content);
            }
            catch
            {
            }
        });

        await Task.WhenAll(tasks);
    }
}
