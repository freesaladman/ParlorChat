using System.Net.WebSockets;

namespace ParlorChat.Database.Services;

public class VoiceChatService : IVoiceChatService
{
    public async Task HandleVoiceConnectionAsync(string token, WebSocket webSocket)
    {
        var buffer = new byte[1024 * 4];
        while (webSocket.State == WebSocketState.Open)
        {
            var result = await webSocket.ReceiveAsync(new ArraySegment<byte>(buffer), CancellationToken.None);
            
            if (result.MessageType == WebSocketMessageType.Close)
            {
                await webSocket.CloseAsync(WebSocketCloseStatus.NormalClosure, "", CancellationToken.None);
            }
        }
    }

    public async Task BroadcastAudioAsync(string chatroomId, byte[] audioData, string sender)
    {
        await Task.CompletedTask;
    }
}