defmodule SwarmAI.Genes.EmailParser do
  @moduledoc """
  Parses basic fields from an email map: %{subject, body}.
  
  ## Example Usage
  
      iex> SwarmAI.Genes.EmailParser.parse(%{subject: "Test", body: "Contact john@example.com"})
      {:ok, %{subject: "Test", body: "Contact john@example.com", emails: ["john@example.com"], ...}}
  """
  
  def spec, do: %{
    id: "language/email_parser@1.0.0",
    version: "1.0.0",
    inputs: [:subject, :body],
    outputs: [:subject, :body, :emails, :phones, :dates, :urls, :money],
    smoke_example: %{subject: "Test Email", body: "Contact us at test@example.com"}
  }
  
  def parse(%{subject: subject, body: body}) when is_binary(subject) and is_binary(body) do
    {:ok,
      %{
        subject: subject,
        body: body,
        emails: scan_emails(body),
        phones: scan_phones(body),
        dates: scan_dates(body),
        urls: scan_urls(body),
        money: scan_money(body)
      }
    }
  end
  def parse(_), do: {:error, :invalid_input}

  defp scan_emails(text), do: Regex.scan(~r/[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}/i, text) |> Enum.map(&List.first/1)
  defp scan_phones(text), do: Regex.scan(~r/\+?\d[\d\s().-]{7,}\d/, text) |> Enum.map(&List.first/1)
  defp scan_dates(text), do: Regex.scan(~r/\b\d{1,2}[-\/]\d{1,2}[-\/]\d{2,4}\b|\b\d{4}-\d{2}-\d{2}\b/, text) |> Enum.map(&List.first/1)
  defp scan_urls(text), do: Regex.scan(~r/(https?:\/\/[\w.-]+(?:\/[\w\-._~:?#@!$&'()*+,;=]*)?)/, text) |> Enum.map(&List.first/1)
  defp scan_money(text), do: Regex.scan(~r/[£$€]\s?\d{1,3}(?:,\d{3})*(?:\.\d{2})?/, text) |> Enum.map(&List.first/1)
end
