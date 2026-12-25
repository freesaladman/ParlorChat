defmodule ParlorChat.Repo.Migrations.CreateChannels do
  use Ecto.Migration

  def change do
    create table(:channels, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :name, :string, null: false
      add :private, :boolean, null: false, default: false
      timestamps(type: :utc_datetime)
    end

    create unique_index(:channels, [:name])

    # Who can see a private channel: people and bots by name, and groups.
    create table(:channel_users, primary_key: false) do
      add :channel_id, references(:channels, type: :binary_id, on_delete: :delete_all),
        primary_key: true

      add :user_id, references(:users, type: :binary_id, on_delete: :delete_all),
        primary_key: true
    end

    create index(:channel_users, [:user_id])

    create table(:channel_groups, primary_key: false) do
      add :channel_id, references(:channels, type: :binary_id, on_delete: :delete_all),
        primary_key: true

      add :group_id, references(:groups, type: :binary_id, on_delete: :delete_all),
        primary_key: true
    end

    create index(:channel_groups, [:group_id])

    # Ids only go up, even after deletes, so clients can page by them.
    create table(:messages) do
      add :channel_id, references(:channels, type: :binary_id, on_delete: :delete_all),
        null: false

      # Messages stay when their author is deleted.
      add :user_id, references(:users, type: :binary_id, on_delete: :nilify_all)
      add :content, :text, null: false
      add :edited_at, :utc_datetime
      timestamps(type: :utc_datetime, updated_at: false)
    end

    create index(:messages, [:channel_id, :id])
    create index(:messages, [:user_id])
  end
end
