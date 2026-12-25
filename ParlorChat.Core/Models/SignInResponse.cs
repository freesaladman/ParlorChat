using System.ComponentModel.DataAnnotations;

namespace ParlorChat.Core.Models;

public class SignInResponse
{
    public required string Token { get; set; }
    public required Guid ChatroomId { get; set; }
    [MaxLength(32)]
    public required string Alias { get; set; }
}
