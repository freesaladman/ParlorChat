defmodule ParlorChatWeb.ErrorJSON do
  @moduledoc "Errors raised outside the controllers, in the same format as `FallbackController`."

  def render(template, _assigns) do
    message = Phoenix.Controller.status_message_from_template(template)
    code = message |> String.downcase() |> String.replace(~r/[^a-z]+/, "_")
    %{error: %{code: code, message: message}}
  end
end
