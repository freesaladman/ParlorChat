using System.Net.WebSockets;

public interface IVoiceChatService
{
    Task HandleVoiceConnectionAsync(string token, WebSocket webSocket);
    Task BroadcastAudioAsync(string chatroomId, byte[] audioData, string sender);
}