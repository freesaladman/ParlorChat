defmodule ParlorChat.Repo.Migrations.CreateGroups do
  use Ecto.Migration

  def change do
    create table(:groups, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :name, :string, null: false
      add :manage_channels, :boolean, null: false, default: false
      add :manage_messages, :boolean, null: false, default: false
      timestamps(type: :utc_datetime)
    end

    create unique_index(:groups, ["lower(name)"], name: :groups_name_index)

    create table(:group_members, primary_key: false) do
      add :group_id, references(:groups, type: :binary_id, on_delete: :delete_all),
        primary_key: true

      add :user_id, references(:users, type: :binary_id, on_delete: :delete_all),
        primary_key: true
    end

    create index(:group_members, [:user_id])
  end
end
