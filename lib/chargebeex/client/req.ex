defmodule Chargebeex.Client.Req do
  @moduledoc """
  Default HTTP client, backed by [Req](https://hexdocs.pm/req).

  Every completed exchange returns `{:ok, status, headers, body}`, whatever the
  status code. `headers` is a list of `{name, value}` pairs with lowercased names,
  one pair per value, and `body` is the raw, undecoded binary.
  Failures reported by Req are returned unchanged as `{:error, exception}`,
  e.g. `{:error, %Req.TransportError{reason: :econnrefused}}`. Note that
  chargebeex's resource functions don't handle `{:error, _}` yet, so such a
  failure currently raises from the public API, as it already did with hackney.

  ## Configuration

  Transport options can be set under this module's key. They are read at call
  time:

      config :chargebeex, Chargebeex.Client.Req,
        receive_timeout: 30_000,
        headers: [{"x-team", "billing"}]

  Only these `Req.request/1` options are supported, and any other key is ignored,
  so configuration can't change the method, URL, body or authentication of a
  request, nor how its response is returned: `headers`, `receive_timeout`,
  `connect_options`, `finch`, `inet6`, `retry`, `retry_delay`, `retry_log_level`,
  `max_retries`, `redirect`, `max_redirects`, `redirect_log_level`, `compressed`
  and `plug`. Set the pool checkout timeout with `finch: [pool_timeout: ...]`.

  Retries are off by default. `retry: :transient` also retries POST requests,
  which can repeat a Chargebee write such as a charge; prefer `:safe_transient`,
  which only retries GET requests.

  Options are applied in this order, each overriding the previous one:

    1. adapter defaults: `redirect: false` and `retry: false`
    2. options from the configuration above
    3. the request itself: `method`, `url`, `body` and `decode_body: false`

  Configured `headers` are added to the request headers. A configured header
  whose name matches a request header is dropped, so it can't replace
  `Authorization` or `Content-Type`. Names are compared case-insensitively, with
  atom names written as Req does (`:x_team` is `x-team`).

  ## Differences from the Hackney client

  Neither client follows redirects or retries by default, and both return the
  raw body. With Req:

    * response header names are lowercased;
    * the `user-agent` header is Req's (`req/<version>`) instead of hackney's;
    * timeouts are Req's defaults, tunable with the options above;
    * failures are Req exceptions rather than hackney's bare reasons.
  """
  @behaviour Chargebeex.ClientBehaviour

  @defaults [redirect: false, retry: false]
  @configurable_keys [
    :receive_timeout,
    :connect_options,
    :finch,
    :inet6,
    :retry,
    :retry_delay,
    :retry_log_level,
    :max_retries,
    :redirect,
    :max_redirects,
    :redirect_log_level,
    :compressed,
    :plug
  ]

  @impl true
  @spec get(binary(), binary(), list()) ::
          {:ok, integer(), [{binary(), binary()}], binary()} | {:error, Exception.t()}
  def get(url, body, headers \\ []), do: send_request(:get, url, body, headers)

  @impl true
  @spec post(binary(), binary(), list()) ::
          {:ok, integer(), [{binary(), binary()}], binary()} | {:error, Exception.t()}
  def post(url, body, headers \\ []), do: send_request(:post, url, body, headers)

  defp send_request(method, url, body, headers) do
    config = Application.get_env(:chargebeex, __MODULE__, [])

    with {:ok, %Req.Response{status: status, headers: resp_headers, body: resp_body}} <-
           Req.request(build_options(config, method, url, body, headers)) do
      {:ok, status, flatten_headers(resp_headers), resp_body}
    end
  end

  defp build_options(config, method, url, body, headers) do
    @defaults
    |> Keyword.merge(Keyword.take(config, @configurable_keys))
    |> Keyword.merge(
      method: method,
      url: url,
      body: request_body(method, body),
      decode_body: false,
      headers: merge_headers(Keyword.get(config, :headers, []), headers)
    )
  end

  # Chargebeex.Client always passes "" as the GET body: send no body at all then.
  defp request_body(:get, ""), do: nil
  defp request_body(_method, body), do: body

  defp merge_headers(configured_headers, request_headers) do
    request_keys = MapSet.new(request_headers, fn {name, _value} -> header_key(name) end)

    configured_headers
    |> Enum.map(fn {name, value} -> {header_name(name), value} end)
    |> Enum.reject(fn {name, _value} -> header_key(name) in request_keys end)
    |> Kernel.++(request_headers)
  end

  # Names atom headers the way Req does, so `:x_team` is sent and compared as "x-team".
  defp header_name(name) when is_atom(name),
    do: name |> Atom.to_string() |> String.replace("_", "-")

  defp header_name(name), do: name

  defp header_key(name), do: name |> header_name() |> String.downcase()

  defp flatten_headers(headers) do
    for {name, values} <- headers, value <- List.wrap(values), do: {String.downcase(name), value}
  end
end
