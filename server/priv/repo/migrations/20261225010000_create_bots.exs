defmodule ParlorChat.Repo.Migrations.CreateBots do
  use Ecto.Migration

  # Bots have no email, but SQLite can't drop NOT NULL from a column. Swapping in
  # a new column avoids rebuilding the table, which would cascade deletes to
  # everything that references users.
  def up do
    alter table(:users) do
      add :bot, :boolean, null: false, default: false
      add :new_email, :string
    end

    execute "UPDATE users SET new_email = email"
    drop unique_index(:users, [:email])

    alter table(:users) do
      remove :email
    end

    rename table(:users), :new_email, to: :email
    create unique_index(:users, [:email])

    create table(:bots, primary_key: false) do
      add :user_id, references(:users, type: :binary_id, on_delete: :delete_all),
        primary_key: true

      add :token_hash, :binary, null: false
    end

    create unique_index(:bots, [:token_hash])
  end

  def down, do: raise(Ecto.MigrationError, "bots have no email, so this can't be undone")
end
