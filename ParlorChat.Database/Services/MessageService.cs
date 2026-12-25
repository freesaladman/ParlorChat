using Microsoft.EntityFrameworkCore;
using ParlorChat.Database.Models;

namespace ParlorChat.Database.Services;

public class MessageService(MessagingDbContext context) : IMessageService
{
    public async Task<WebhookMessagePayload> SendMessageAsync(Guid chatroomId, string sender, string message, List<AttachmentInfo>? attachments = null)
    {
        var messageId = Guid.NewGuid().ToString();
        var timestamp = DateTime.UtcNow;

        var messageEntity = new Message
        {
            MessageId = messageId,
            ChatroomId = chatroomId,
            Sender = sender,
            Content = message,
            Attachments = attachments,
            Timestamp = timestamp
        };

        context.Messages.Add(messageEntity);
        await context.SaveChangesAsync();

        return new WebhookMessagePayload 
        {
            Message = message,
            MessageId = messageId,
            ChatroomId = chatroomId,
            Sender = sender,
            Timestamp = timestamp,
            Attachments = attachments
        };
    }

    public async Task<List<WebhookMessagePayload>> GetPendingMessagesAsync(Guid chatroomId, string alias)
    {
        var messages = await context.Messages
            .Where(m => m.ChatroomId == chatroomId)
            .OrderBy(m => m.Timestamp)
            .ToListAsync();

        return messages.Select(m => new WebhookMessagePayload
            {
                MessageId = m.MessageId,
                ChatroomId = m.ChatroomId,
                Message = m.Content,
                Sender = m.Sender,
                Timestamp = m.Timestamp,
                Attachments = m.Attachments
            })
            .ToList();
    }
}
