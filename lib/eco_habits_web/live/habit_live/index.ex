defmodule EcoHabitsWeb.HabitLive.Index do
  use EcoHabitsWeb, :live_view

  alias EcoHabits.Habits

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_scope={@current_scope}>
      <.header>
        Listing Habits
        <:actions>
          <.button variant="primary" navigate={~p"/habits/new"}>
            <.icon name="hero-plus" /> New Habit
          </.button>
        </:actions>
      </.header>

<.table
  id="habits"
  rows={@streams.habits}
  row_click={fn {_id, habit} -> JS.navigate(~p"/habits/#{habit}") end}
>
  <:col :let={{_id, habit}} label="Título">
    {habit.title}
  </:col>

  <:col :let={{_id, habit}} label="Pontos">
    {habit.points}
  </:col>

  <:action :let={{_id, habit}}>
    <.link navigate={~p"/habits/#{habit}/edit"}>
      Editar
    </.link>
  </:action>

  <:action :let={{id, habit}}>
    <.link
      phx-click={JS.push("delete", value: %{id: habit.id}) |> hide("##{id}")}
      data-confirm="Tem certeza?"
    >
      Excluir
    </.link>
  </:action>
</.table>
    </Layouts.app>
    """
  end

  @impl true
  def mount(_params, _session, socket) do
    if connected?(socket) do
      Habits.subscribe_habits(socket.assigns.current_scope)
    end

    {:ok,
     socket
     |> assign(:page_title, "Listing Habits")
     |> stream(:habits, list_habits(socket.assigns.current_scope))}
  end

  @impl true
  def handle_event("delete", %{"id" => id}, socket) do
    habit = Habits.get_habit!(socket.assigns.current_scope, id)
    {:ok, _} = Habits.delete_habit(socket.assigns.current_scope, habit)

    {:noreply, stream_delete(socket, :habits, habit)}
  end

  @impl true
  def handle_info({type, %EcoHabits.Habits.Habit{}}, socket)
      when type in [:created, :updated, :deleted] do
    {:noreply, stream(socket, :habits, list_habits(socket.assigns.current_scope), reset: true)}
  end

  defp list_habits(current_scope) do
    Habits.list_habits(current_scope)
  end
end
