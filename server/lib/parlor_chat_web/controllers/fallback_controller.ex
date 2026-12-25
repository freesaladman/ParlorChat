defmodule ParlorChatWeb.FallbackController do
  @moduledoc "Turns every `{:error, reason}` into the API's one error format."

  use ParlorChatWeb, :controller

  @errors %{
    invalid_request: {400, "A required field is missing or has the wrong type."},
    unauthorized: {401, "Log in first."},
    invalid_credentials: {401, "The email or password is wrong."},
    login_expired: {401, "This login has expired. Start again."},
    forbidden: {403, "You don't have permission to do this."},
    bots_not_allowed: {403, "Bots can't do this."},
    not_found: {404, "There is nothing with that id."},
    totp_already_enabled: {409, "An authenticator app is already set up."},
    invalid_code: {422, "The code is wrong or has expired."},
    rate_limited: {429, "Too many attempts. Wait 15 minutes and try again."}
  }

  def call(conn, {:error, %Ecto.Changeset{} = changeset}) do
    fields =
      Ecto.Changeset.traverse_errors(changeset, fn {message, opts} ->
        Regex.replace(~r/%{(\w+)}/, message, fn _, key ->
          opts |> Keyword.get(String.to_existing_atom(key), key) |> to_string()
        end)
      end)

    send_error(conn, 422, "invalid_fields", "Some fields are not valid.", %{fields: fields})
  end

  def call(conn, {:error, reason}) do
    {status, message} = Map.fetch!(@errors, reason)
    send_error(conn, status, reason, message, %{})
  end

  defp send_error(conn, status, code, message, extra) do
    conn
    |> put_status(status)
    |> json(%{error: Map.merge(%{code: code, message: message}, extra)})
  end
end
