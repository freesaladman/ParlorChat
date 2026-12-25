namespace ParlorChat.Core.Models;

public class SendMessageRequest
{
    public required string Message { get; set; }
    public required string Token { get; set; }
    public List<AttachmentInfo>? Attachments { get; set; }
}
