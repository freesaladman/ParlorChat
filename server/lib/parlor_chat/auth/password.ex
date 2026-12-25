defmodule ParlorChat.Auth.Password do
  @moduledoc """
  The default way to prove who you are: email and password.

  Nothing outside this module knows passwords exist. Another login system does
  the same job by producing a `User` and passing it to `ParlorChat.Auth.Login`.
  """

  import Ecto.Changeset
  import Ecto.Query

  alias ParlorChat.Accounts.{Sessions, User}
  alias ParlorChat.Auth.{EmailCode, PasswordCredential, Registration}
  alias ParlorChat.{Notifier, RateLimit, Repo, Settings}

  @max_length 128

  @doc """
  Starts a sign-up and emails a code. Returns an id to confirm it with.

  An email that already has an account gets the same answer, so callers can't
  tell. Its owner gets an email saying so instead of a code.
  """
  def register(attrs) do
    changeset =
      %Registration{}
      |> User.identity_changeset(attrs)
      |> cast(attrs, [:password])
      |> validate_password()
      |> validate_username_free()

    with {:ok, registration} <- apply_action(changeset, :insert),
         :ok <- RateLimit.check({:email, registration.email}, 5) do
      password_hash = Pbkdf2.hash_pwd_salt(registration.password)

      if Repo.exists?(from u in User, where: u.email == ^registration.email) do
        Notifier.already_registered(registration.email)
        {:ok, Ecto.UUID.generate()}
      else
        {:ok, {id, code}} =
          Repo.transact(fn ->
            {id, code} = EmailCode.issue("registration")
            Repo.insert!(%{registration | id: id, password: nil, password_hash: password_hash})
            {:ok, {id, code}}
          end)

        Notifier.registration_code(registration.email, code)
        {:ok, id}
      end
    end
  end

  @doc "Finishes a sign-up. The server's first account becomes its admin."
  def confirm_registration(id, code) do
    with {:ok, entry} <- EmailCode.check("registration", id, code) do
      Repo.transact(fn ->
        # Using up the code deletes the registration too, so read it first.
        registration = Repo.get(Registration, entry.id)

        with :ok <- EmailCode.consume(entry),
             {:ok, user} <- insert_user(registration) do
          Repo.insert!(%PasswordCredential{
            user_id: user.id,
            password_hash: registration.password_hash
          })

          {:ok, user}
        end
      end)
    end
  end

  defp insert_user(registration) do
    attrs = Map.take(registration, [:email, :username])

    case %User{} |> User.changeset(attrs) |> Repo.insert() do
      {:ok, user} ->
        if Settings.claim_admin?(),
          do: user |> change(admin: true) |> Repo.update(),
          else: {:ok, user}

      # The same email signed up twice and the other one finished first.
      {:error, %{errors: [{:email, _} | _]}} ->
        {:error, :invalid_code}

      {:error, changeset} ->
        {:error, changeset}
    end
  end

  def authenticate(email, password) do
    email = User.normalize_email(email)

    query =
      from u in User,
        join: c in PasswordCredential,
        on: c.user_id == u.id,
        where: u.email == ^email,
        select: {u, c.password_hash}

    with :ok <- RateLimit.check({:login, email}, 20) do
      case Repo.one(query) do
        {user, hash} ->
          if matches?(password, hash), do: {:ok, user}, else: {:error, :invalid_credentials}

        nil ->
          Pbkdf2.no_user_verify()
          {:error, :invalid_credentials}
      end
    end
  end

  @doc "Asks a logged-in user for their password again before a sensitive change."
  def confirm(%User{} = user, password) do
    with {:ok, _user} <- authenticate(user.email, password), do: :ok
  end

  @doc "Emails a reset code. Returns an id even when no account has that email."
  def request_reset(email) do
    email = User.normalize_email(email)

    with :ok <- RateLimit.check({:email, email}, 5) do
      case Repo.get_by(User, email: email) do
        nil ->
          {:ok, Ecto.UUID.generate()}

        user ->
          {id, code} = EmailCode.issue("password_reset", user.id)
          Notifier.password_reset_code(user.email, code)
          {:ok, id}
      end
    end
  end

  @doc "Sets a new password and logs the user out everywhere. MFA stays on."
  def reset(id, code, password) do
    changeset = %Registration{} |> cast(%{password: password}, [:password]) |> validate_password()

    with {:ok, _} <- apply_action(changeset, :update),
         {:ok, entry} <- EmailCode.check("password_reset", id, code) do
      hash = Pbkdf2.hash_pwd_salt(password)

      Repo.transact(fn ->
        with :ok <- EmailCode.consume(entry) do
          Repo.insert!(%PasswordCredential{user_id: entry.user_id, password_hash: hash},
            on_conflict: {:replace, [:password_hash, :updated_at]},
            conflict_target: :user_id
          )

          EmailCode.delete_for_user(entry.user_id)
          Sessions.revoke_all(%User{id: entry.user_id})
          {:ok, :reset}
        end
      end)
    end
  end

  # Too long to be anyone's password. Does the same work as a real check, so the
  # response time doesn't reveal that the account exists.
  defp matches?(password, _hash) when byte_size(password) > @max_length * 4,
    do: Pbkdf2.no_user_verify()

  defp matches?(password, hash), do: Pbkdf2.verify_pass(password, hash)

  defp validate_password(changeset) do
    changeset
    |> validate_required([:password])
    |> validate_length(:password, min: 10, max: @max_length)
  end

  defp validate_username_free(changeset) do
    validate_change(changeset, :username, fn :username, username ->
      if Repo.exists?(from u in User, where: u.username == ^username),
        do: [username: "has already been taken"],
        else: []
    end)
  end
end
