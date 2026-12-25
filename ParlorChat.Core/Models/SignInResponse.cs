using System.ComponentModel.DataAnnotations;

public class SignInResponse
{
    public required string Token { get; set; }
    public required Guid ChatroomId { get; set; }
    [MaxLength(32)]
    public required string Alias { get; set; }
}