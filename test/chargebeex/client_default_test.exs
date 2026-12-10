defmodule Chargebeex.ClientDefaultTest do
  # Removes the globally configured :http_client, so it must not run concurrently with other tests.
  use ExUnit.Case, async: false

  setup :without_configured_http_client
  setup {Req.Test, :verify_on_exit!}

  @customer %{"customer" => %{"id" => "foo", "first_name" => "Jane"}}

  test "retrieving a resource is served by the Req client when none is configured" do
    Req.Test.expect(Chargebeex.Client.Req, fn conn ->
      assert conn.method == "GET"
      assert conn.request_path == "/api/v2/customers/foo"
      Req.Test.json(conn, @customer)
    end)

    assert {:ok, %Chargebeex.Customer{id: "foo", first_name: "Jane"}} =
             Chargebeex.Customer.retrieve("foo")
  end

  test "creating a resource is served by the Req client when none is configured" do
    Req.Test.expect(Chargebeex.Client.Req, fn conn ->
      assert conn.method == "POST"
      assert conn.request_path == "/api/v2/customers"
      Req.Test.json(conn, @customer)
    end)

    assert {:ok, %Chargebeex.Customer{id: "foo"}} =
             Chargebeex.Customer.create(%{first_name: "Jane"})
  end

  defp without_configured_http_client(_context) do
    original = Application.fetch_env(:chargebeex, :http_client)
    Application.delete_env(:chargebeex, :http_client)

    on_exit(fn ->
      case original do
        {:ok, client} -> Application.put_env(:chargebeex, :http_client, client)
        :error -> Application.delete_env(:chargebeex, :http_client)
      end
    end)
  end
end
