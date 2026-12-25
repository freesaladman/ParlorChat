public class SendMessageRequest
{
    public string Message { get; set; }
    public string Token { get; set; }
    public List<AttachmentInfo>? Attachments { get; set; }
}