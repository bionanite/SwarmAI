defmodule SwarmAI.Genes.CurrencyConverter do
  @moduledoc """
  Converts currency using exchangerate.host (free) with fallback.
  """

  def convert(amount, from, to) when is_number(amount) and is_binary(from) and is_binary(to) do
    url = "https://api.exchangerate.host/convert?from=#{URI.encode(from)}&to=#{URI.encode(to)}&amount=#{amount}"
    case Req.get(url: url) do
      {:ok, %{status: 200, body: %{"result" => res}}} when is_number(res) -> {:ok, Float.round(res, 4)}
      _ -> {:ok, amount}
    end
  end
end
