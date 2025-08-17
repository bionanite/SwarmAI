defmodule SwarmAI.Genes.NotificationHub do
  @moduledoc """
  Sends notifications to Slack webhook or stdout.
  """

  def notify(%{channel: :slack, text: text}) do
    case System.get_env("SLACK_WEBHOOK_URL") do
      nil -> {:error, :no_webhook}
      url ->
        body = %{"text" => text}
        case Req.post(url: url, json: body) do
          {:ok, %{status: 200}} -> {:ok, :sent}
          {:ok, %{status: s}} -> {:error, {:http_error, s}}
          {:error, reason} -> {:error, reason}
        end
    end
  end

  def notify(%{channel: :stdout, text: text}) do
    IO.puts("[SLACK-FAKE] #{text}")
    {:ok, :sent}
  end
end
