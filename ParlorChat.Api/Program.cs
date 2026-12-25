using Microsoft.EntityFrameworkCore;
using ParlorChat.Api.Endpoints;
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

app.MapAllEndpoints();

app.Run();
