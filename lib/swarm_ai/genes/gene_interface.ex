defmodule SwarmAI.Genes.GeneInterface do
  @moduledoc """
  Common interface utilities for all genes.
  Provides standardized success/error handling and data format utilities.
  """

  @doc """
  Returns a standardized success response.
  """
  def success(data, type, metadata \\ %{}) do
    {:ok, %{
      data: data,
      type: type,
      metadata: metadata
    }}
  end

  @doc """
  Returns a standardized error response.
  """
  def error(message, reason) do
    {:error, %{
      message: message,
      reason: reason
    }}
  end

  @doc """
  Chain multiple genes together, passing output of one as input to the next.
  """
  def chain(%{genes: genes, initial_data: data, ctx: ctx}) do
    Enum.reduce_while(genes, {:ok, %{data: data, ctx: ctx}}, fn
      {module, function, opts}, {:ok, acc} ->
        input = Map.merge(acc, opts)
        case apply(module, function, [input]) do
          {:ok, result} -> {:cont, {:ok, result}}
          {:error, _} = err -> {:halt, err}
        end
      _, acc ->
        {:cont, acc}
    end)
  end

  @doc """
  Validate gene output matches its spec.
  """
  def validate_output(%{spec: spec, output: output}) do
    expected_keys = Map.get(spec, :outputs, [])
    output_keys = Map.keys(output)
    
    missing = expected_keys -- output_keys
    if missing == [] do
      {:ok, output}
    else
      {:error, "Missing output keys: #{inspect(missing)}"}
    end
  end

  @doc """
  Transform data between different formats.
  """
  def transform_data(%{data: data, from: from_type, to: to_type}) do
    case {from_type, to_type} do
      {same, same} -> {:ok, data}
      {:text, :json} -> Jason.decode(data)
      {:json, :text} -> {:ok, Jason.encode!(data)}
      _ -> {:error, "Unsupported transformation: #{from_type} -> #{to_type}"}
    end
  end

  @doc """
  Merge contexts from parallel gene executions.
  """
  def merge_contexts(%{contexts: contexts}) do
    merged = Enum.reduce(contexts, %{}, fn ctx, acc ->
      Map.merge(acc, ctx, fn
        _k, v1, v2 when is_number(v1) and is_number(v2) -> v1 + v2
        _k, _v1, v2 -> v2
      end)
    end)
    {:ok, %{merged_context: merged}}
  end
end