namespace ParlorChat.Core.Models;

public class AttachmentInfo
{
    public string FileName { get; set; } = string.Empty;
    public string ContentType { get; set; } = string.Empty;
    public long Size { get; set; }
    public string? Url { get; set; }
}
