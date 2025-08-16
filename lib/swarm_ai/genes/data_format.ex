defmodule SwarmAI.Genes.DataFormat do
  @moduledoc """
  Data format detection and conversion utilities for genes.
  """

  defstruct [:data, :type, :metadata]

  @doc """
  Detect the type of data.
  """
  def detect_type(data) when is_binary(data), do: :text
  def detect_type(data) when is_map(data), do: :json
  def detect_type(data) when is_list(data), do: :list
  def detect_type(data) when is_boolean(data), do: :boolean
  def detect_type(data) when is_number(data), do: :number
  def detect_type(_), do: :unknown

  @doc """
  Create a new DataFormat struct.
  """
  def new(data, type \\ nil, metadata \\ %{}) do
    %__MODULE__{
      data: data,
      type: type || detect_type(data),
      metadata: metadata
    }
  end

  @doc """
  Convert data to a specific format.
  """
  def convert(%__MODULE__{data: data, type: from_type}, to_type) do
    case {from_type, to_type} do
      {same, same} -> {:ok, data}
      {:text, :json} -> Jason.decode(data)
      {:json, :text} -> {:ok, Jason.encode!(data)}
      _ -> {:error, "Cannot convert from #{from_type} to #{to_type}"}
    end
  end
end