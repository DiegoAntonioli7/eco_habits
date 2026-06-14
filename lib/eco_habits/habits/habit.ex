defmodule EcoHabits.Habits.Habit do
  use Ecto.Schema
  import Ecto.Changeset

  schema "habits" do
    field :title, :string
    field :description, :string
    field :points, :integer

    belongs_to :user, EcoHabits.Accounts.User

    timestamps(type: :utc_datetime)
  end

  def changeset(habit, attrs, user_scope) do
    habit
    |> cast(attrs, [:title, :description, :points])
    |> validate_required([:title])
    |> put_change(:user_id, user_scope.user.id)
  end
end