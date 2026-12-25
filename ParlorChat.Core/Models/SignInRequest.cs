using System.ComponentModel.DataAnnotations;

namespace ParlorChat.Core.Models;

public class SignInRequest
{
    [MaxLength(32)]
    public string Alias { get; set; } = "(anonymous)";
    public required Guid ChatroomId { get; set; }
    public required string PrivateKey { get; set; }
    public required string WebhookUrl { get; set; }
}
