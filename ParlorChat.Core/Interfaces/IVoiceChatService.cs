using System.Net.WebSockets;

namespace ParlorChat.Core.Interfaces;

public interface IVoiceChatService
{
    Task HandleVoiceConnectionAsync(string token, WebSocket webSocket);
    Task BroadcastAudioAsync(Guid chatroomId, byte[] audioData, string sender);
}
