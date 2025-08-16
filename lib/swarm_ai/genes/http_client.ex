
defmodule SwarmAI.Genes.HttpClient do
  @moduledoc """
  Thin wrapper around Req for HTTP GET/POST with sane defaults.
  """
  @default_ua "SwarmAI/1.0 (Elixir)"
  @default_timeout 30_000

  def get!(url, ua \\ @default_ua, opts \\ []) when is_binary(url) do
    Req.get!(Keyword.merge([url: url, headers: [{"user-agent", ua}], receive_timeout: @default_timeout], opts)).body
  end

  def post!(url, body, headers \\ [], opts \\ []) when is_binary(url) do
    Req.post!(Keyword.merge([url: url, json: body, headers: headers, receive_timeout: @default_timeout], opts)).body
  end
end
