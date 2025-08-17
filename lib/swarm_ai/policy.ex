
defmodule SwarmAI.Policy do
  @moduledoc """
  Enhanced Policy module with better error handling and validation.
  """
  
  require Logger

  def allowed_host?(url, allow) when is_binary(url) and is_list(allow) do
    try do
      uri = URI.parse(url)
      host = uri.host
      scheme = uri.scheme
      
      # Validate basic URL structure
      if not host or not scheme do
        false
      else
        ip = parse_ip_address(host)
        private_ip? = is_private_ip?(ip)
        scheme in ["http", "https"] and host in allow and not private_ip?
      end
    rescue
      _ -> 
        Logger.warning("Failed to parse URL for policy check: #{url}")
        false
    end
  end
  def allowed_host?(_, _), do: false
  
  def ensure_allowed!(url, allow) do
    if allowed_host?(url, allow) do
      :ok
    else
      raise(ArgumentError, "Host not allowlisted: #{url}")
    end
  end
  
  def charge!(%{budget: b} = ctx, cost) when is_number(b) and is_number(cost) and b >= cost do
    %{ctx | budget: b - cost}
  end
  def charge!(ctx, cost) when is_map(ctx) and is_number(cost) do
    budget = Map.get(ctx, :budget, 0)
    if is_number(budget) and budget >= cost do
      Map.put(ctx, :budget, budget - cost)
    else
      raise(ArgumentError, "Budget exceeded: requested #{cost}, available #{budget}")
    end
  end  
  def charge!(_, _), do: raise(ArgumentError, "Invalid budget charge parameters")
  
  def require_approval!(ctx, tag) when is_map(ctx) do
    approvals = Map.get(ctx, :approvals, [])
    if is_list(approvals) and tag in approvals do
      :ok
    else
      raise(ArgumentError, "Approval required: #{tag}")
    end
  end
  def require_approval!(_, _), do: raise(ArgumentError, "Invalid approval check parameters")
  
  def llm_charge!(ctx, cost_usd) when is_map(ctx) and is_number(cost_usd) do
    llm = Map.get(ctx, :llm, %{})
    cap = Map.get(llm, :daily_usd_cap, 0) || 0
    spend = Map.get(llm, :spend_usd, 0) || 0
    
    if is_number(cap) and is_number(spend) do
      if cap > 0 and spend + cost_usd > cap do
        raise(ArgumentError, "LLM daily cap exceeded: #{spend + cost_usd} > #{cap}")
      else
        put_in(ctx, [:llm, :spend_usd], spend + cost_usd)
      end
    else
      raise(ArgumentError, "Invalid LLM budget configuration")
    end
  end
  def llm_charge!(_, _), do: raise(ArgumentError, "Invalid LLM charge parameters")
  
  # Helper functions
  
  defp parse_ip_address(host) when is_binary(host) do
    case :inet.parse_address(String.to_charlist(host)) do
      {:ok, addr} -> addr
      _ -> nil
    end
  end
  
  defp is_private_ip?(nil), do: false
  defp is_private_ip?({10, _, _, _}), do: true
  defp is_private_ip?({172, a, _, _}) when a >= 16 and a <= 31, do: true
  defp is_private_ip?({192, 168, _, _}), do: true
  defp is_private_ip?({127, _, _, _}), do: true
  defp is_private_ip?({0, 0, 0, 0}), do: true
  defp is_private_ip?({_, _, _, _, _, _, _, _}), do: true  # treat IPv6 as private
  defp is_private_ip?(_), do: false
end
