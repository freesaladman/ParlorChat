using Microsoft.EntityFrameworkCore;
using ParlorChat.Database.Models;

namespace ParlorChat.Database;

public class MessagingDbContext(DbContextOptions<MessagingDbContext> options) : DbContext(options)
{
    public DbSet<User> Users { get; set; }
    public DbSet<Message> Messages { get; set; }
    public DbSet<WebhookRegistration> WebhookRegistrations { get; set; }
    public DbSet<Chatroom> Chatrooms { get; set; }
    public DbSet<ChatroomAccess> ChatroomAccess { get; set; }

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<Message>()
            .Property(m => m.Attachments)
            .HasConversion(
                v => System.Text.Json.JsonSerializer.Serialize(v, (System.Text.Json.JsonSerializerOptions?)null),
                v => System.Text.Json.JsonSerializer.Deserialize<List<AttachmentInfo>>(v, (System.Text.Json.JsonSerializerOptions?)null)
            );

        modelBuilder.Entity<User>()
            .HasIndex(u => new { u.Alias, u.ChatroomId })
            .IsUnique();

        modelBuilder.Entity<WebhookRegistration>()
            .HasIndex(w => w.Token)
            .IsUnique();

        modelBuilder.Entity<Chatroom>()
            .HasIndex(c => c.ChatroomId)
            .IsUnique();

        modelBuilder.Entity<ChatroomAccess>()
            .HasIndex(ca => new { ca.ChatroomId, ca.Alias })
            .IsUnique();
    }
}