<p align="center">
  <img src="logo.png" />
</p>

# Chargebeex

Chargebeex is an Elixir implementation of [Chargebee
API](https://apidocs.chargebee.com/docs/api).

This is a heavily inspired fork of the original work by [Nicolas
Marlier](https://github.com/NicolasMarlier/chargebee-elixir)

## Project status

Chargebeex is used for several months in production at Welcome to the Jungle.

## Installation

The package can be installed by adding `chargebeex` to your list of dependencies in `mix.exs`:

```elixir
# mix.exs
def deps do
  [
    {:chargebeex, "~> 0.11"}
  ]
end
```

## Configuration

Chargebeex can be configured using [Config](https://hexdocs.pm/elixir/1.12/Config.html) or environment variables.

### Config

```elixir
config :chargebeex,
  namespace: "my-namespace",
  api_key: "my-api-key"
```

### Environment variables

```
export CHARGEBEEX_API_KEY=my-api-key
export CHARGEBEEX_NAMESPACE=my-namespace
```

### HTTP client

Requests go through `Chargebeex.Client.Req`, backed by [Req](https://hexdocs.pm/req), by
default. You can tune it, switch to the hackney-based client, or plug in your own.

#### Req (default)

Transport options can be set under the client's own key:

```elixir
config :chargebeex, Chargebeex.Client.Req,
  receive_timeout: 30_000,
  headers: [{"x-team", "billing"}]
```

Only transport options are read: `headers`, `receive_timeout`, `connect_options`,
`finch`, `inet6`, `retry`, `retry_delay`, `retry_log_level`, `max_retries`,
`redirect`, `max_redirects`, `redirect_log_level`, `compressed` and `plug`. Set the
pool checkout timeout with `finch: [pool_timeout: ...]`. They're applied in this
order, each overriding the previous one:

1. the client's defaults: `redirect: false` and `retry: false`
2. your configuration
3. the request itself: method, URL, body, and the raw (undecoded) response body

Configured headers are added to each request, but never replace a header the
request already sets, such as `Authorization` or `Content-Type`.

Retries are off by default. `retry: :transient` also retries POST requests, which can
repeat a Chargebee write such as a charge; prefer `retry: :safe_transient`, which only
retries GET requests.

#### Hackney

hackney is an optional dependency. To use the hackney-based client, add hackney to your
dependencies and select it:

```elixir
# mix.exs
{:hackney, "~> 4.0"}

# config/config.exs
config :chargebeex, http_client: Chargebeex.Client.Hackney
```

Selecting the Hackney client without the hackney dependency raises an
`ArgumentError` on each request.

#### Your own client

Any module implementing `Chargebeex.ClientBehaviour` can be used, for example to route
requests through your application's own HTTP stack. `get/3` receives `""` as its body.
Both callbacks return `{:ok, status, headers, body}` for any completed exchange, with the
raw response body, or `{:error, reason}`. The resource functions don't handle
`{:error, reason}` yet, so returning it currently raises from calls such as
`Chargebeex.Customer.retrieve/1`:

```elixir
defmodule MyApp.ChargebeeClient do
  @behaviour Chargebeex.ClientBehaviour

  @impl true
  def get(url, _body, headers), do: request(:get, url, nil, headers)

  @impl true
  def post(url, body, headers), do: request(:post, url, body, headers)

  defp request(method, url, body, headers) do
    options = [
      method: method,
      url: url,
      body: body,
      headers: headers,
      decode_body: false,
      retry: false,
      redirect: false
    ]

    with {:ok, response} <- Req.request(options) do
      headers = for {name, values} <- response.headers, value <- values, do: {name, value}
      {:ok, response.status, headers, response.body}
    end
  end
end
```

```elixir
config :chargebeex, http_client: MyApp.ChargebeeClient
```

## Usage

```elixir
{:ok, %Chargebeex.Customer{}} = Chargebeex.Customer.retrieve("foobar")
{:ok, [%Chargebeex.Customer{}], [%Chargebeex.Customer{}]} = Chargebeex.Customer.list()
{:ok, %Chargebeex.Customer{}} = Chargebeex.Customer.update("foobar", %{name: "updated"})
{:ok, %Chargebeex.Customer{}} = Chargebeex.Customer.delete("foobar")
```

### Custom Fields

Chargebee provides a way to add user-specific fields for resources like
Customer, Subscriptions, ... called [Custom
Fields](https://www.chargebee.com/docs/2.0/custom_fields.html).

These fields are prepended with the `cf_` prefix. These fields can be accessed
in the special `custom_fields` field of the structure. Please note Custom Fields
are only available for Customers, Subscriptions, Product Families, Plans,
Addons and Price Points.

#### Example

```elixir
 iex> Chargebeex.Customer.retrieve("barbaz")
 {:ok, %Chargebeex.Customer{
     id: "barbaz",
     allow_direct_debit: false,
     custom_fields: %{
       "cf_my_custom_field" => "foobar"
     },
     [...]}
  }
```

### Extra Resources

Some ressources can have extra infos returned along them. For example, when
querying a Customer, if any card or subscription is linked to this customer,
these resources will also be returned. For internal API simplification, these
fields can be accessed in the `resources` field of the structure.

#### Example

```elixir
 iex> Chargebeex.Customer.retrieve("barbaz")
 {:ok, %Chargebeex.Customer{
     id: "barbaz",
     allow_direct_debit: false,
      resources: %{
        "card" => %Chargebeex.Card{
          billing_addr1: "my_address",
          billing_addr2: nil,
          billing_city: "Paris",
          ...
          }
      }
     [...]}
  }
```

### Telemetry Integration

Chargebeex now supports `:telemetry`, allowing users to instrument and monitor API calls using telemetry events. This enables integration with various observability tools.

#### Telemetry Events

Chargebeex emits the following telemetry events for each API request:

- `[:chargebeex, :request, :start]`: Emitted when an API request starts.
- `[:chargebeex, :request, :stop]`: Emitted when an API request completes.

When making API calls, telemetry events will automatically be emitted:

```elixir
Chargebeex.Client.get("/customers")
```

This will emit :start and :stop telemetry events with metadata such as the HTTP method, URL, and status code, which can be processed by your telemetry handler.

For more information on `:telemetry`, visit the [official documentation](https://hexdocs.pm/telemetry/).

## Upgrading to 0.11

The default HTTP client changed from hackney to Req, and hackney is now an optional
dependency. Without any configuration, requests now go through `Chargebeex.Client.Req`.
As before, redirects are not followed, requests are not retried, and response bodies
are returned raw. Some things differ:

- response header names are lowercased;
- the `user-agent` header is Req's (`req/<version>`) instead of hackney's;
- timeouts are Req's defaults. Tune them with, for example,
  `config :chargebeex, Chargebeex.Client.Req, receive_timeout: 30_000`;
- transport failures from the client are Req exceptions, such as
  `{:error, %Req.TransportError{reason: :econnrefused}}`, instead of hackney's bare
  reasons.

To keep using hackney, add `{:hackney, "~> 4.0"}` to your dependencies and
set `config :chargebeex, http_client: Chargebeex.Client.Hackney`. If you already set
that option, you must now declare hackney yourself.

## Run tests

```sh
mix test
```

## License

MIT
