defmodule EcoHabits.Repo.Migrations.CreateHabits do
  use Ecto.Migration

  def change do
    create table(:habits) do
      add :title, :string, null: false
      add :description, :text
      add :points, :integer, default: 10

      add :user_id,
          references(:users, on_delete: :delete_all),
          null: false

      timestamps(type: :utc_datetime)
    end

    create index(:habits, [:user_id])
  end
end