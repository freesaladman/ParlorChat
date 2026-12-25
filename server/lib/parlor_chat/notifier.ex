defmodule ParlorChat.Notifier do
  @moduledoc """
  Sends account emails in the background, so response times don't reveal
  whether an email was sent.
  """

  import Swoosh.Email

  require Logger

  def registration_code(email, code) do
    deliver(email, "Your ParlorChat sign-up code", """
    Your sign-up code is #{code}. It expires in 15 minutes.

    If you didn't try to sign up, ignore this email.
    """)
  end

  def already_registered(email) do
    deliver(email, "You already have a ParlorChat account", """
    Someone tried to sign up with this email address, but it already has an account.

    If it was you, log in instead, or reset your password if you forgot it.
    """)
  end

  def password_reset_code(email, code) do
    deliver(email, "Your ParlorChat password reset code", """
    Your password reset code is #{code}. It expires in 15 minutes.

    If you didn't ask for this, ignore this email. Your password has not changed.
    """)
  end

  def login_code(email, code) do
    deliver(email, "Your ParlorChat login code", """
    Your login code is #{code}. It expires in 15 minutes.

    If you aren't logging in right now, someone else has your password. Reset it.
    """)
  end

  defp deliver(to, subject, body) do
    email =
      new()
      |> to(to)
      |> from({"ParlorChat", Application.fetch_env!(:parlor_chat, :mail_from)})
      |> subject(subject)
      |> text_body(body)

    {:ok, _pid} =
      Task.Supervisor.start_child(ParlorChat.TaskSupervisor, fn ->
        case ParlorChat.Mailer.deliver(email) do
          {:ok, _} -> :ok
          {:error, reason} -> Logger.error("Could not send email: #{inspect(reason)}")
        end
      end)

    :ok
  end
end
