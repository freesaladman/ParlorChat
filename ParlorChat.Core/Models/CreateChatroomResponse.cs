public class CreateChatroomResponse
{
    public string ChatroomId { get; set; } = string.Empty;
    public string PrivateKey { get; set; } = string.Empty;
    public string Name { get; set; } = string.Empty;
    public bool IsPublic { get; set; }
}