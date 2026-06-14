defmodule EcoHabitsWeb.UserLive.Settings do
  use EcoHabitsWeb, :live_view

  on_mount {EcoHabitsWeb.UserAuth, :require_sudo_mode}

  alias EcoHabits.Accounts
  alias EcoHabits.Habits

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_scope={@current_scope}>
      <div class="max-w-4xl mx-auto">

        <.header>
          Account Settings
          <:subtitle>
            Manage your account email address and password settings
          </:subtitle>
        </.header>

        <!-- PERFIL -->
        <div class="card bg-base-200 shadow-md p-6 mb-8">
          <h2 class="text-xl font-bold mb-4">
            Meu Perfil
          </h2>

          <div class="space-y-2">
            <p>
              <strong>Nome:</strong>
              {@current_scope.user.name}
            </p>

            <p>
              <strong>Email:</strong>
              {@current_scope.user.email}
            </p>

            <p>
              <strong>Bio:</strong>
              {@current_scope.user.bio || "Nenhuma bio cadastrada"}
            </p>

            <p class="text-lg font-semibold">
              Pontuação Total: {@total_points}
            </p>
          </div>
        </div>

        <!-- EDITAR PERFIL -->
        <div class="card bg-base-200 shadow-md p-6 mb-8">
          <h2 class="text-xl font-bold mb-4">
            Editar Perfil
          </h2>

          <.form
            for={@profile_form}
            id="profile_form"
            phx-submit="save_profile"
          >
            <.input
              field={@profile_form[:name]}
              type="text"
              label="Nome"
            />

            <.input
              field={@profile_form[:bio]}
              type="textarea"
              label="Bio"
            />

            <.button variant="primary">
              Salvar Perfil
            </.button>
          </.form>
        </div>

        <!-- EMAIL -->
        <.form
          for={@email_form}
          id="email_form"
          phx-submit="update_email"
          phx-change="validate_email"
        >
          <.input
            field={@email_form[:email]}
            type="email"
            label="Email"
            autocomplete="username"
            spellcheck="false"
            required
          />

          <.button
            variant="primary"
            phx-disable-with="Changing..."
          >
            Change Email
          </.button>
        </.form>

        <div class="divider" />

        <!-- SENHA -->
        <.form
          for={@password_form}
          id="password_form"
          action={~p"/users/update-password"}
          method="post"
          phx-change="validate_password"
          phx-submit="update_password"
          phx-trigger-action={@trigger_submit}
        >
          <input
            name={@password_form[:email].name}
            type="hidden"
            id="hidden_user_email"
            value={@current_email}
          />

          <.input
            field={@password_form[:password]}
            type="password"
            label="New password"
            autocomplete="new-password"
            required
          />

          <.input
            field={@password_form[:password_confirmation]}
            type="password"
            label="Confirm new password"
            autocomplete="new-password"
          />

          <.button
            variant="primary"
            phx-disable-with="Saving..."
          >
            Save Password
          </.button>
        </.form>

      </div>
    </Layouts.app>
    """
  end

  @impl true
  def mount(%{"token" => token}, _session, socket) do
    socket =
      case Accounts.update_user_email(
             socket.assigns.current_scope.user,
             token
           ) do
        {:ok, _user} ->
          put_flash(socket, :info, "Email changed successfully.")

        {:error, _} ->
          put_flash(
            socket,
            :error,
            "Email change link is invalid or it has expired."
          )
      end

    {:ok, push_navigate(socket, to: ~p"/users/settings")}
  end

  @impl true
  def mount(_params, _session, socket) do
    user = socket.assigns.current_scope.user

    email_changeset =
      Accounts.change_user_email(
        user,
        %{},
        validate_unique: false
      )

    password_changeset =
      Accounts.change_user_password(
        user,
        %{},
        hash_password: false
      )

    profile_changeset =
      Accounts.change_user_profile(user)

    total_points =
      Habits.total_points(user.id)

    socket =
      socket
      |> assign(:current_email, user.email)
      |> assign(:total_points, total_points)
      |> assign(:email_form, to_form(email_changeset))
      |> assign(:password_form, to_form(password_changeset))
      |> assign(:profile_form, to_form(profile_changeset))
      |> assign(:trigger_submit, false)

    {:ok, socket}
  end

  @impl true
  def handle_event(
        "save_profile",
        %{"user" => user_params},
        socket
      ) do
    user = socket.assigns.current_scope.user

    case Accounts.update_user_profile(
           user,
           user_params
         ) do
      {:ok, updated_user} ->
        profile_form =
          Accounts.change_user_profile(updated_user)
          |> to_form()

        socket =
          socket
          |> assign(:profile_form, profile_form)
          |> assign(
            :current_scope,
            %{socket.assigns.current_scope | user: updated_user}
          )
          |> put_flash(
            :info,
            "Perfil atualizado com sucesso!"
          )

        {:noreply, socket}

      {:error, changeset} ->
        {:noreply,
         assign(
           socket,
           :profile_form,
           to_form(changeset)
         )}
    end
  end

  @impl true
  def handle_event("validate_email", params, socket) do
    %{"user" => user_params} = params

    email_form =
      socket.assigns.current_scope.user
      |> Accounts.change_user_email(
        user_params,
        validate_unique: false
      )
      |> Map.put(:action, :validate)
      |> to_form()

    {:noreply, assign(socket, email_form: email_form)}
  end

  @impl true
  def handle_event("update_email", params, socket) do
    %{"user" => user_params} = params

    user = socket.assigns.current_scope.user

    true = Accounts.sudo_mode?(user)

    case Accounts.change_user_email(user, user_params) do
      %{valid?: true} = changeset ->
        Accounts.deliver_user_update_email_instructions(
          Ecto.Changeset.apply_action!(
            changeset,
            :insert
          ),
          user.email,
          &url(
            ~p"/users/settings/confirm-email/#{&1}"
          )
        )

        {:noreply,
         put_flash(
           socket,
           :info,
           "A link to confirm your email change has been sent."
         )}

      changeset ->
        {:noreply,
         assign(
           socket,
           :email_form,
           to_form(changeset, action: :insert)
         )}
    end
  end

  @impl true
  def handle_event("validate_password", params, socket) do
    %{"user" => user_params} = params

    password_form =
      socket.assigns.current_scope.user
      |> Accounts.change_user_password(
        user_params,
        hash_password: false
      )
      |> Map.put(:action, :validate)
      |> to_form()

    {:noreply,
     assign(socket, password_form: password_form)}
  end

  @impl true
  def handle_event("update_password", params, socket) do
    %{"user" => user_params} = params

    user = socket.assigns.current_scope.user

    true = Accounts.sudo_mode?(user)

    case Accounts.change_user_password(
           user,
           user_params
         ) do
      %{valid?: true} = changeset ->
        {:noreply,
         assign(
           socket,
           trigger_submit: true,
           password_form: to_form(changeset)
         )}

      changeset ->
        {:noreply,
         assign(
           socket,
           password_form:
             to_form(changeset,
               action: :insert
             )
         )}
    end
  end
end