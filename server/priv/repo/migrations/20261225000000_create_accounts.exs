defmodule ParlorChat.Repo.Migrations.CreateAccounts do
  use Ecto.Migration

  def change do
    create table(:users, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :email, :string, null: false
      add :username, :string, null: false
      add :admin, :boolean, null: false, default: false
      add :auth_epoch, :integer, null: false, default: 0
      timestamps(type: :utc_datetime)
    end

    create unique_index(:users, [:email])
    create unique_index(:users, [:username])

    create table(:password_credentials, primary_key: false) do
      add :user_id, references(:users, type: :binary_id, on_delete: :delete_all),
        primary_key: true

      add :password_hash, :string, null: false
      timestamps(type: :utc_datetime)
    end

    create table(:email_codes, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :purpose, :string, null: false
      add :user_id, references(:users, type: :binary_id, on_delete: :delete_all)
      add :code_hash, :binary, null: false
      add :attempts, :integer, null: false, default: 0
      add :expires_at, :utc_datetime, null: false
    end

    create index(:email_codes, [:user_id])

    create table(:registrations, primary_key: false) do
      add :id, references(:email_codes, type: :binary_id, on_delete: :delete_all),
        primary_key: true

      add :email, :string, null: false
      add :username, :string, null: false
      add :password_hash, :string, null: false
    end

    create table(:sessions, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :user_id, references(:users, type: :binary_id, on_delete: :delete_all), null: false
      add :token_hash, :binary, null: false
      add :mfa, :boolean, null: false, default: false
      add :expires_at, :utc_datetime, null: false
      timestamps(type: :utc_datetime, updated_at: false)
    end

    create unique_index(:sessions, [:token_hash])
    create index(:sessions, [:user_id])

    create table(:totp_devices, primary_key: false) do
      add :user_id, references(:users, type: :binary_id, on_delete: :delete_all),
        primary_key: true

      add :secret, :binary, null: false
      add :last_step, :integer, null: false, default: 0
      add :confirmed_at, :utc_datetime
    end

    create table(:recovery_codes, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :user_id, references(:users, type: :binary_id, on_delete: :delete_all), null: false
      add :code_hash, :binary, null: false
    end

    create index(:recovery_codes, [:user_id])

    create table(:server_settings) do
      add :mfa_required, :boolean, null: false, default: false
      add :admin_claimed, :boolean, null: false, default: false
    end

    execute "INSERT INTO server_settings (id, mfa_required, admin_claimed) VALUES (1, false, false)",
            "DELETE FROM server_settings"
  end
end
