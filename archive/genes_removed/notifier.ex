defmodule SwarmAI.Genes.Notifier do
  @moduledoc """
  Simple stdout notifier.
  """

  def deliver(%{channel: :stdout, to: who, subject: s, body: b}) do
    IO.puts("[Notify -> #{who}] #{s}\n#{b}\n")
    :ok
  end
end
