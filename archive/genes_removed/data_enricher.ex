defmodule SwarmAI.Genes.DataEnricher do
  @moduledoc """
  Enriches company/person data via Clearbit if available; otherwise passthrough.
  """

  def enrich(%{email: email} = data) when is_binary(email) do
    case System.get_env("CLEARBIT_KEY") do
      nil -> {:ok, Map.put(data, :enriched, false)}
      key -> person_clearbit(data, key, email)
    end
  end

  def enrich(%{domain: domain} = data) when is_binary(domain) do
    case System.get_env("CLEARBIT_KEY") do
      nil -> {:ok, Map.put(data, :enriched, false)}
      key -> company_clearbit(data, key, domain)
    end
  end

  def enrich(data) when is_map(data), do: {:ok, Map.put(data, :enriched, false)}

  defp person_clearbit(data, key, email) do
    url = "https://person.clearbit.com/v2/combined/find?email=" <> URI.encode(email)
    headers = [{"authorization", "Basic " <> Base.encode64(key <> ":")}]
    case Req.get(url: url, headers: headers) do
      {:ok, %{status: 200, body: body}} -> {:ok, Map.merge(data, %{enriched: true, clearbit: body})}
      _ -> {:ok, Map.put(data, :enriched, false)}
    end
  end

  defp company_clearbit(data, key, domain) do
    url = "https://company.clearbit.com/v2/companies/find?domain=" <> URI.encode(domain)
    headers = [{"authorization", "Basic " <> Base.encode64(key <> ":")}]
    case Req.get(url: url, headers: headers) do
      {:ok, %{status: 200, body: body}} -> {:ok, Map.merge(data, %{enriched: true, clearbit: body})}
      _ -> {:ok, Map.put(data, :enriched, false)}
    end
  end
end
