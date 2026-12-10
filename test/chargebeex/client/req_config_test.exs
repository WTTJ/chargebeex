defmodule Chargebeex.Client.ReqConfigTest do
  # Mutates the application env, so it must not run concurrently with other tests.
  use ExUnit.Case, async: false

  alias Chargebeex.Client.Req, as: ReqClient

  @url "https://test-namespace.chargebee.com/api/v2/customers"
  @plug {Req.Test, ReqClient}

  setup {Req.Test, :verify_on_exit!}

  setup do
    original = Application.fetch_env!(:chargebeex, ReqClient)
    on_exit(fn -> Application.put_env(:chargebeex, ReqClient, original) end)
  end

  defp configure(options),
    do: Application.put_env(:chargebeex, ReqClient, [plug: @plug] ++ options)

  defp stub_recording_headers do
    Req.Test.stub(ReqClient, fn conn ->
      send(self(), {:headers, conn.req_headers})
      Plug.Conn.send_resp(conn, 200, "")
    end)
  end

  defp header_values(headers, name), do: for({^name, value} <- headers, do: value)

  describe "configured options" do
    test "override the adapter's redirect default" do
      configure(redirect: true)

      Req.Test.stub(ReqClient, fn
        %{request_path: "/api/v2/customers"} = conn ->
          conn
          |> Plug.Conn.put_resp_header("location", "/api/v2/elsewhere")
          |> Plug.Conn.send_resp(302, "")

        conn ->
          Plug.Conn.send_resp(conn, 200, "redirected")
      end)

      assert {:ok, 200, _headers, "redirected"} = ReqClient.get(@url, "", [])
    end

    test "override the adapter's retry default" do
      configure(retry: :transient, retry_delay: 0, retry_log_level: false)

      Req.Test.expect(ReqClient, &Plug.Conn.send_resp(&1, 503, ""))
      Req.Test.expect(ReqClient, &Plug.Conn.send_resp(&1, 200, ""))

      assert {:ok, 200, _headers, _body} = ReqClient.get(@url, "", [])
    end

    test "retry: :transient also replays a POST" do
      configure(retry: :transient, retry_delay: 0, retry_log_level: false, max_retries: 1)

      Req.Test.expect(ReqClient, 2, &Plug.Conn.send_resp(&1, 503, ""))

      assert {:ok, 503, _headers, _body} = ReqClient.post(@url, "name=foo", [])
    end

    test "cannot change the request sent or how the response is returned" do
      configure(
        url: "https://evil.example.com",
        method: :delete,
        body: "hijacked",
        params: [x: 1],
        json: %{x: 1},
        form: [x: 1],
        form_multipart: [x: "1"],
        auth: {:bearer, "x"},
        aws_sigv4: [access_key_id: "a", secret_access_key: "b", service: :s3],
        decode_body: true,
        http_errors: :raise,
        into: []
      )

      Req.Test.stub(ReqClient, fn conn ->
        {:ok, body, conn} = Plug.Conn.read_body(conn)

        send(
          self(),
          {:request, conn.method, conn.host, conn.query_string, body,
           Plug.Conn.get_req_header(conn, "authorization")}
        )

        conn
        |> Plug.Conn.put_status(422)
        |> Req.Test.json(%{"id" => "foo"})
      end)

      assert {:ok, 422, _headers, ~s({"id":"foo"})} =
               ReqClient.post(@url, "name=foo", [{"Authorization", "Basic abc"}])

      assert_received {:request, "POST", "test-namespace.chargebee.com", "", "name=foo",
                       ["Basic abc"]}
    end

    test "cannot turn on body decoding" do
      configure(decode_body: true)
      Req.Test.stub(ReqClient, &Req.Test.json(&1, %{"id" => "foo"}))

      assert {:ok, 200, _headers, ~s({"id":"foo"})} = ReqClient.get(@url, "", [])
    end
  end

  describe "over a real connection" do
    # Starts a one-shot TCP server that reports the raw request it receives, then
    # replies with `response`, or never replies when `response` is nil.
    defp start_raw_server(response) do
      {:ok, listener} = :gen_tcp.listen(0, [:binary, active: false, reuseaddr: true])
      {:ok, port} = :inet.port(listener)
      test_pid = self()

      spawn_link(fn ->
        {:ok, socket} = :gen_tcp.accept(listener)
        {:ok, request} = :gen_tcp.recv(socket, 0, 1_000)
        send(test_pid, {:raw_request, String.downcase(request)})

        if response do
          :gen_tcp.send(socket, response)
          :gen_tcp.close(socket)
        else
          Process.sleep(:infinity)
        end
      end)

      "http://127.0.0.1:#{port}/"
    end

    @ok_response "HTTP/1.1 200 OK\r\ncontent-length: 0\r\n\r\n"

    test "an empty POST body is sent with an explicit zero content length" do
      Application.put_env(:chargebeex, ReqClient, [])
      url = start_raw_server(@ok_response)

      assert {:ok, 200, _headers, ""} = ReqClient.post(url, "", [])
      assert_receive {:raw_request, request}
      assert request =~ "content-length: 0\r\n"
    end

    test "a GET is sent without a body" do
      Application.put_env(:chargebeex, ReqClient, [])
      url = start_raw_server(@ok_response)

      assert {:ok, 200, _headers, ""} = ReqClient.get(url, "", [])
      assert_receive {:raw_request, request}
      refute request =~ "content-length"
      refute request =~ "transfer-encoding"
    end

    test "a configured receive_timeout is applied" do
      Application.put_env(:chargebeex, ReqClient, receive_timeout: 50)
      url = start_raw_server(nil)

      # Req's own default is 15s: finishing well under a second proves the setting applied.
      {elapsed_us, result} = :timer.tc(fn -> ReqClient.get(url, "", []) end)

      assert {:error, %Req.TransportError{reason: :timeout}} = result
      assert elapsed_us < 1_000_000
    end
  end

  describe "configured headers" do
    for {shape, headers} <- [
          list: [{"x-team", "a"}],
          map: %{"x-team" => "a"},
          atom: [x_team: "a"]
        ] do
      test "given as a #{shape} are added to the request headers" do
        configure(headers: unquote(Macro.escape(headers)))
        stub_recording_headers()

        {:ok, status, _headers, _body} = ReqClient.get(@url, "", [{"Authorization", "Basic abc"}])

        assert status == 200

        assert_received {:headers, headers}
        assert header_values(headers, "x-team") == ["a"]
        assert header_values(headers, "authorization") == ["Basic abc"]
      end
    end

    test "cannot replace the request Authorization header" do
      configure(headers: [{"AUTHORIZATION", "Bearer hijack"}], auth: {:bearer, "x"})
      stub_recording_headers()

      {:ok, status, _headers, _body} = ReqClient.get(@url, "", [{"Authorization", "Basic abc"}])

      assert status == 200

      assert_received {:headers, headers}
      assert header_values(headers, "authorization") == ["Basic abc"]
    end

    test "cannot replace the request Content-Type header, even as an atom name" do
      configure(headers: [content_type: "text/plain"])
      stub_recording_headers()

      {:ok, status, _headers, _body} =
        ReqClient.post(@url, "name=foo", [{"Content-Type", "application/x-www-form-urlencoded"}])

      assert status == 200

      assert_received {:headers, headers}
      assert header_values(headers, "content-type") == ["application/x-www-form-urlencoded"]
      assert header_values(headers, "content_type") == []
    end
  end
end
