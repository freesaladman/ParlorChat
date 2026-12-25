defmodule ParlorChatWeb.ConnCase do
  @moduledoc """
  This module defines the test case to be used by
  tests that require setting up a connection.

  Such tests rely on `Phoenix.ConnTest` and also
  import other functionality to make it easier
  to build common data structures and query the data layer.

  Finally, if the test case interacts with the database,
  we enable the SQL sandbox, so changes done to the database
  are reverted at the end of every test. If you are using
  PostgreSQL, you can even run database tests asynchronously
  by setting `use ParlorChatWeb.ConnCase, async: true`, although
  this option is not recommended for other databases.
  """

  use ExUnit.CaseTemplate

  using do
    quote do
      # The default endpoint for testing
      @endpoint ParlorChatWeb.Endpoint

      use ParlorChatWeb, :verified_routes

      # Import conveniences for testing with connections
      import Plug.Conn
      import Phoenix.ConnTest
      import ParlorChatWeb.ConnCase
    end
  end

  setup tags do
    ParlorChat.DataCase.setup_sandbox(tags)
    # Rate limits live in memory, so the sandbox doesn't reset them.
    if !tags[:async], do: :ets.delete_all_objects(ParlorChat.RateLimit)
    {:ok, conn: Phoenix.ConnTest.build_conn()}
  end
end
