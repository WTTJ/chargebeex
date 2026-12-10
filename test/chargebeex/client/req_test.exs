defmodule Chargebeex.Client.ReqTest do
  use ExUnit.Case, async: true

  alias Chargebeex.Client.Req, as: ReqClient

  @url "https://test-namespace.chargebee.com/api/v2/customers"

  setup {Req.Test, :verify_on_exit!}

  defp stub(fun), do: Req.Test.stub(ReqClient, fun)
  defp expect(fun), do: Req.Test.expect(ReqClient, fun)

  describe "get/3" do
    test "sends a GET and returns status, response headers and the undecoded body" do
      stub(fn conn ->
        send(self(), {:request, conn.method, Plug.Conn.get_req_header(conn, "authorization")})

        conn
        |> Plug.Conn.put_resp_header("x-request-id", "abc")
        |> Req.Test.json(%{"customer" => %{"id" => "foo"}})
      end)

      assert {:ok, 200, headers, body} =
               ReqClient.get(@url, "", [{"Authorization", "Basic dGVzdA=="}])

      assert {"x-request-id", "abc"} in headers
      assert body == ~s({"customer":{"id":"foo"}})
      assert_received {:request, "GET", ["Basic dGVzdA=="]}
    end

    test "sends the query string unchanged" do
      stub(fn conn ->
        send(self(), {:query, conn.query_string})
        Plug.Conn.send_resp(conn, 200, "")
      end)

      assert {:ok, 200, _headers, _body} =
               ReqClient.get(@url <> "?email[is]=a%2Bb%40x.com", "", [])

      assert_received {:query, "email[is]=a%2Bb%40x.com"}
    end

    test "returns error statuses without raising" do
      stub(fn conn ->
        conn
        |> Plug.Conn.put_status(404)
        |> Req.Test.json(%{"message" => "not found"})
      end)

      assert {:ok, 404, _headers, ~s({"message":"not found"})} = ReqClient.get(@url, "", [])
    end

    test "returns an empty body as an empty string" do
      stub(&Plug.Conn.send_resp(&1, 204, ""))

      assert {:ok, 204, _headers, ""} = ReqClient.get(@url, "", [])
    end

    test "returns lowercased header names, one pair per value" do
      stub(fn conn ->
        conn
        |> Plug.Conn.prepend_resp_headers([
          {"Set-Cookie", "a=1"},
          {"Set-Cookie", "b=2"},
          {"X-Request-Id", "abc"}
        ])
        |> Plug.Conn.send_resp(200, "")
      end)

      assert {:ok, 200, headers, _body} = ReqClient.get(@url, "", [])
      assert {"set-cookie", "a=1"} in headers
      assert {"set-cookie", "b=2"} in headers
      assert {"x-request-id", "abc"} in headers
    end
  end

  describe "post/3" do
    test "sends a POST with the encoded form body and content type" do
      stub(fn conn ->
        {:ok, body, conn} = Plug.Conn.read_body(conn)

        send(
          self(),
          {:request, conn.method, body, Plug.Conn.get_req_header(conn, "content-type")}
        )

        Plug.Conn.send_resp(conn, 200, "")
      end)

      assert {:ok, 200, _headers, _body} =
               ReqClient.post(@url, "name=foo", [
                 {"Content-Type", "application/x-www-form-urlencoded"}
               ])

      assert_received {:request, "POST", "name=foo", ["application/x-www-form-urlencoded"]}
    end
  end

  describe "transport failures" do
    test "are returned as the Req exception, without raising or retrying" do
      expect(&Req.Test.transport_error(&1, :econnrefused))

      assert {:error, %Req.TransportError{reason: :econnrefused}} = ReqClient.get(@url, "", [])
    end
  end

  describe "redirects and server errors" do
    # Req would retry the GET 503 on its own, so that row checks the adapter turns retries off.
    for {method, status} <- [get: 302, get: 503, post: 302, post: 503] do
      test "#{method} returns #{status} as-is after a single call" do
        expect(fn conn ->
          conn
          |> Plug.Conn.put_resp_header("location", "/elsewhere")
          |> Plug.Conn.send_resp(unquote(status), "")
        end)

        assert {:ok, unquote(status), _headers, _body} =
                 apply(ReqClient, unquote(method), [@url, "", []])
      end
    end
  end
end
