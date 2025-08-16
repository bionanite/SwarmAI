defmodule SwarmAI.Genes.Scheduler do
  @moduledoc """
  Schedules work for later. Uses Process.send_after for light tasks.
  For durable jobs, wire to Oban in the app layer.
  """

  @doc """
  Schedule an MFA to run after `in_ms` milliseconds.
  """
  def schedule_mfa({mod, fun, args}, in_ms) when is_integer(in_ms) and in_ms >= 0 do
    caller = self()
    ref = make_ref()
    pid =
      spawn(fn ->
        Process.sleep(in_ms)
        res = apply(mod, fun, args)
        send(caller, {:scheduled_result, ref, res})
      end)
    {:ok, %{ref: ref, pid: pid}}
  end
end
