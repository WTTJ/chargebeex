defmodule Chargebeex.Client.Hackney do
  @moduledoc """
  HTTP client backed by [hackney](https://hexdocs.pm/hackney).

  hackney is an optional dependency. To use this client, add `{:hackney, "~> 4.0"}`
  to your dependencies and set `config :chargebeex, http_client: Chargebeex.Client.Hackney`.
  """
  @behaviour Chargebeex.ClientBehaviour

  def get(url, body, headers \\ []) do
    request(:get, url, body, headers, [:with_body])
  end

  def post(url, body, headers \\ []) do
    request(:post, url, body, headers, [:with_body])
  end

  defp request(verb, url, body, headers, opts) do
    verb
    |> :hackney.request(
      url,
      headers,
      body,
      opts
    )
  end
end
