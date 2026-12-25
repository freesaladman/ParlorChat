using Microsoft.EntityFrameworkCore;
using ParlorChat.Core.Models;
using ParlorChat.Database;
using ParlorChat.Database.Services;

var builder = WebApplication.CreateBuilder(args);

builder.Services.AddEndpointsApiExplorer();
builder.Services.AddSwaggerGen();
builder.Services.AddHttpClient();

builder.Services.AddDbContext<MessagingDbContext>(options =>
    options.UseSqlite("Data Source=parlor-chat.db"));

builder.Services.AddScoped<IChatroomService, ChatroomService>();
builder.Services.AddScoped<IAuthService, AuthService>();
builder.Services.AddScoped<IMessageService, MessageService>();
builder.Services.AddScoped<IVoiceChatService, VoiceChatService>();
builder.Services.AddScoped<IWebhookService, WebhookService>();

var app = builder.Build();

using (var scope = app.Services.CreateScope())
{
    var context = scope.ServiceProvider.GetRequiredService<MessagingDbContext>();
    context.Database.EnsureCreated();
}

if (app.Environment.IsDevelopment())
{
    app.UseSwagger();
    app.UseSwaggerUI();
}

app.UseWebSockets();

app.MapPost("/api/chatrooms", async (
    CreateChatroomRequest request,
    IChatroomService chatroomService) =>
{
    var response = await chatroomService.CreateChatroomAsync(request.Name, request.IsPublic, request.OwnerAlias);
    return Results.Ok(response);
})
.WithName("CreateChatroom")
.WithTags("Chatrooms");

app.MapPost("/api/signin", async (
    SignInRequest request, 
    IAuthService authService, 
    IWebhookService webhookService,
    IChatroomService chatroomService) =>
{
    var hasAccess = await chatroomService.ValidateAccessAsync(request.ChatroomId, request.PrivateKey);
    
    if (!hasAccess)
    {
        return Results.Unauthorized();
    }

    var token = await authService.GenerateTokenAsync(request.Alias, request.ChatroomId);
    
    await webhookService.RegisterWebhookAsync(token, request.Alias, request.ChatroomId, request.WebhookUrl);
    await webhookService.SendPendingMessagesAsync(token, request.ChatroomId);
    
    return Results.Ok(new SignInResponse
    {
        Token = token,
        ChatroomId = request.ChatroomId,
        Alias = request.Alias
    });
})
.WithName("SignIn")
.WithTags("Authentication");



app.MapGet("/api/voice/{token}", async (
    string token, 
    HttpContext context, 
    IVoiceChatService voiceChatService, 
    IAuthService authService) =>
{
    var (isValid, alias, chatroomId) = await authService.ValidateTokenAsync(token);
    
    if (!isValid || alias == null || chatroomId == null)
    {
        context.Response.StatusCode = 401;
        return;
    }

    if (!context.WebSockets.IsWebSocketRequest)
    {
        context.Response.StatusCode = 400;
        return;
    }

    var webSocket = await context.WebSockets.AcceptWebSocketAsync();
    await voiceChatService.HandleVoiceConnectionAsync(token, webSocket);
})
.WithName("VoiceChat")
.WithTags("Voice");

app.Run();